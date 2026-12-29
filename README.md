# waysdrop (Dart / Flutter)

Official Waysdrop SDK for Dart 3.5+ and Flutter.

Partner API (`/api/*`), webhook helpers, and **OAuth** (Sign in with Waysdrop) in `package:waysdrop/oauth.dart`.

Running a courier company? Your server uses the [Courier API](#courier-api-run-a-courier-company) in `package:waysdrop/courier.dart`.

```bash
dart pub add waysdrop
```

## Authentication

API keys are sent as the `api-key` header.

| Key type | Prefix                                        | Default base URL                                                                |
| -------- | --------------------------------------------- | ------------------------------------------------------------------------------- |
| Secret   | `wsp_live_` / `wsp_staging_` + 64 hex         | staging → `https://staging-api.waysdrop.com`, live → `https://api.waysdrop.com` |
| Public   | `wsp_pub_live_` / `wsp_pub_staging_` + 64 hex | same                                                                            |

```dart
import 'package:waysdrop/waysdrop.dart';

inferKeyType(apiKey); // ApiKeyType.secret | ApiKeyType.public
```

### Public API keys (v1.2+)

Public keys work in the browser on quote/geo and payment routes (configure **allowed origins** in the dashboard). Deliveries, wallet, and packages require the **secret** key on your backend.

## Client

```dart
import 'package:waysdrop/waysdrop.dart';

final client = WaysdropClient(
  apiKey: Platform.environment['WAYSDROP_API_KEY']!,
  displayCurrency: 'NGN',
);

final account = await client.getAccount();
client.close();
```

Errors throw `WaysdropException` (`statusCode`, `message`, `details`, `quota`, `path`, `retryAfterSeconds`, `correlationId`, `code`, `field`, `reason`, `errors`, `nextStep`). A 422 `RECIPIENT_PHONE_REQUIRED` throws the subclass `RecipientPhoneRequiredException`.

```dart
try {
  await client.createMultiStopDelivery(body, idempotencyKey: key);
} on RecipientPhoneRequiredException catch (e) {
  print('Add a phone to drop-off ${e.dropoffIndex} (${e.field})');
} on WaysdropException catch (e) {
  if (isWaysdropException(e, 'INSUFFICIENT_FUNDS')) {
    // Top up the merchant wallet; nothing was charged.
  } else if (isWaysdropException(e, 'IDEMPOTENCY_REQUEST_IN_PROGRESS')) {
    // Retry the same call, with the same key, after e.retryAfterSeconds.
  } else {
    for (final problem in e.errors) {
      print('${problem.field}: ${problem.message}');
    }
    print('${e.statusCode} ${e.code} ${e.message} ${e.nextStep} ${e.correlationId}');
  }
}
```

`code` is `details.code` (`multiStopErrorStatus` lists the multi-stop codes with their status), `field` and `reason` are `details.field` and `details.reason`, and `retryAfterSeconds` comes from `Retry-After`. New codes can appear: fall back on `statusCode`.

`commonErrorStatus` has the codes any `/api/*` call can return, `storefrontErrorStatus` those of the Storefront API, `paymentErrorStatus` those of `createPaymentCheckout`, `cancelDeliveryErrorStatus` those of cancelling, and `webhookErrorStatus` those of `client.webhooks`. `PRICING_UNAVAILABLE` is 422 on a delivery (sending it again does not help) and 503 on the Storefront (try again in a moment).

| Status | `code` | What to do |
| --- | --- | --- |
| 400 | `VALIDATION_FAILED` | Fix the fields in `errors` (`field`, `message`). It is empty when no single field is wrong, such as a body that is not JSON: read `message`. |
| 401, 403 | `API_KEY_...`, `SECRET_KEY_IN_BROWSER` | The key is missing, wrong, expired, switched off or not allowed here. `nextStep` says what to do. |
| 402 | `API_BILLING_UNPAID` | Top up your merchant wallet. |
| 403 | `API_KEY_STORE_SUSPENDED` | Waysdrop suspended a store of your account. Contact support. The same key works again when the suspension ends. |
| 409 | `IDEMPOTENCY_KEY_REUSED` | This key was used with another body. Nothing was done. To retry, send the first body again; for something new, use a new key. |
| 422 | `PAYMENT_UNAVAILABLE` | We can't open a payment page for this amount or country. Nothing was created or charged. |
| 413, 415 | `PAYLOAD_TOO_LARGE`, `UNSUPPORTED_MEDIA_TYPE` | Change the request. Sending it again does not help. |
| 429 | `RATE_LIMITED`, `QUOTA_EXCEEDED` | Wait `retryAfterSeconds`. |
| 503 | `MAINTENANCE` | Nothing was done. Send it again after `retryAfterSeconds`, with the same `idempotencyKey`. |
| 503 | `SERVICE_BUSY` | The problem is on our side. Keep the key and the shopper token, and try again after `retryAfterSeconds`, with the same `idempotencyKey`. |

`nextStep` is for you and your team: don't show it to shoppers. Log `correlationId`, and send it to Waysdrop support when you need help. `toString()` does not include them.

---

## API reference

### Account

| Method         | HTTP               | Returns          |
| -------------- | ------------------ | ---------------- |
| `getAccount()` | `GET /api/account` | `AccountSummary` |

### Locations

| Method                           | HTTP                 | Parameters |
| -------------------------------- | -------------------- | ---------- |
| `listCountries({search, limit})` | `GET /api/countries` | optional   |
| `listStates({search, limit})`    | `GET /api/states`    | optional   |
| `listCities({search, limit})`    | `GET /api/cities`    | optional   |

### Routing & pricing

| Method                          | HTTP                   | Returns             |
| ------------------------------- | ---------------------- | ------------------- |
| `getRoute(origin, destination)` | `POST /api/route`      | `RouteDataResponse` |
| `listFleetTypes()`              | `GET /api/fleet-types` | `List<FleetType>`   |
| `getPricing(body, {currency})`  | `POST /api/pricing`    | `PricingResponse`   |

```dart
final pricing = await client.getPricing(
  {
    'origin': {'address': 'Ikeja, Lagos'},
    'destination': {'address': 'Lekki, Lagos'},
    'packagesId': ['package-uuid'],
    'courierSelection': 'ANYONE',
  },
  currency: 'NGN',
);
```

### Packages

| Method                                    | HTTP                      | Returns                 |
| ----------------------------------------- | ------------------------- | ----------------------- |
| `createOrUpdatePackage(body, {currency})` | `POST /api/package`       | `DeliveryPackage`       |
| `deletePackage(packageId)`                | `DELETE /api/package/:id` | `void`                  |
| `listPackages({currency})`                | `GET /api/packages`       | `List<DeliveryPackage>` |

#### Photos of a package

| Method | HTTP | Returns |
| --- | --- | --- |
| `uploadImages(files)` | `POST /file/bulk-upload?use=delivery` | `UploadImagesResponse` |

Upload the photo first, then save its address on the package:

```dart
final uploaded = await client.uploadImages([const ImageFile.path('./shoes.jpg')]);
final image = uploaded.urls.first.url;
if (image == null) throw StateError('The photo was not saved. Send it again.');

await client.createOrUpdatePackage({
  'name': 'Shoes',
  'quantity': 1,
  'weight': const PackageWeightInput(value: '1.2', unit: PackageWeightUnit.kg).toJson(),
  'image': image, // within 24 hours of the upload
});
```

- **What you can send:** 1 to 7 images of up to 9 MB each, as JPG, PNG, WebP, GIF or AVIF. An image is `ImageFile.bytes`, `ImageFile.stream` or `ImageFile.path` (not in a web page: there are no files there).
- **iPhone photos** are often HEIC files, which are not accepted. Turn them into a JPG or PNG first.
- **A wrong file is refused before anything is sent**, with an `ArgumentError` that says which one and why. The API checks again, and answers with status 400, 413 or 415.
- **`urls` has one entry per image, in your order.** One that could not be saved has `error` `UPLOAD_FAILED` and no `url`: send that one again.
- **Photos are private.** An address opens for 15 to 30 minutes, so don't save it to show later.
- Each upload is one billed call, however many images it has. Seven large photos can take longer than 30 seconds to send: give the client a longer `timeout`.

### Deliveries

| Method                                    | HTTP                           | Returns                  |
| ----------------------------------------- | ------------------------------ | ------------------------ |
| `createDeliveryRequest(body, {currency, idempotencyKey})` | `POST /api/request`            | `CreateDeliveryResponse` |
| `cancelDeliveryRequest(deliveryId)`       | `POST /api/request/:id/cancel` | `CancelDeliveryResponse` |
| `resendCollectionLink(deliveryId)`        | `POST /api/deliveries/:id/collection-link` | `ResendCollectionLinkResponse` |
| `listDeliveries({params})`                | `GET /api/deliveries`          | `ListDeliveriesResponse` |
| `getDelivery(deliveryId, {currency})`     | `GET /api/deliveries/:id`      | `DeliveryDetail`         |

To make a retry of a create safe, pass an `idempotencyKey`: use a new key for each delivery, and the same key with the same body on every retry of it. You then get the first delivery back and are charged once. The same key with another body is a 409 `IDEMPOTENCY_KEY_REUSED`: nothing is created or charged. Without a key, every call creates a delivery.

`listDeliveries` accepts a `Map<String, String>` with keys like `status`, `search`, `page`, `limit`.

### Multi-stop deliveries

Up to 10 pickups and 20 drop-offs (21 stops) as **one delivery for one courier**. Quote first (free), then book the quote, or book the stops directly. Secret key only.

| Method                                                              | HTTP                         | Returns                    |
| ------------------------------------------------------------------- | ---------------------------- | -------------------------- |
| `quoteMultiStopDelivery(body)`                                      | `POST /api/deliveries/quote` | `MultiStopQuote`           |
| `createMultiStopDelivery(body, {idempotencyKey, currency})`         | `POST /api/deliveries`       | `MultiStopDeliveryResult`  |

```dart
// 1. Packages carry their weight: {value, unit} with kg, g, lb, t or l.
final shoes = await client.createOrUpdatePackage({
  'name': 'Shoes',
  'quantity': 1,
  'weight': const PackageWeightInput(value: '1.2', unit: PackageWeightUnit.kg).toJson(),
});
final rice = await client.createOrUpdatePackage({
  'name': 'Rice',
  'quantity': 2,
  'weight': const PackageWeightInput(value: '25', unit: PackageWeightUnit.kg).toJson(),
});

// 2. Quote: refs name your pickups and packages; each package is collected once and delivered once.
final quote = await client.quoteMultiStopDelivery(DeliveryStopsRequest(
  pickups: [
    PickupInput(
      ref: 'shop',
      address: const StopAddressInput(address: '12 Allen Avenue, Ikeja, Lagos'),
      packages: [
        PickupPackageInput(ref: 'shoes', packageId: shoes.id),
        PickupPackageInput(ref: 'rice', packageId: rice.id),
      ],
    ),
  ],
  dropoffs: [
    const DropoffInput(
      address: StopAddressInput(address: '45 Admiralty Way, Lekki, Lagos'),
      recipient: RecipientContact(name: 'Ada Obi', phone: '+2348000000000'),
      packageRefs: ['shoes'],
    ),
    DropoffInput(
      address: const StopAddressInput(address: '7 Awolowo Road, Ikoyi, Lagos'),
      recipient: const RecipientContact(name: 'Tunde Bello', phone: '+2348000000001'),
      packageRefs: ['rice'],
      // Collect NGN 15,000.00 for the goods before handing over.
      payOnDelivery: DropoffPayOnDeliveryInput(amount: minorUnits(BigInt.from(1500000), 'NGN')),
    ),
  ],
));
print(parseMinorUnits(quote.total)); // 750000: integer minor units

// 3. Book it within 15 minutes. One idempotency key per booking: send the same key and the same body on every retry.
final idempotencyKey = 'order-48291:1'; // any key matching ^[A-Za-z0-9_.:-]{1,255}$, e.g. a UUID
try {
  final booked = await client.createMultiStopDelivery(
    CreateMultiStopDelivery(
      source: CreateFromQuote(quote.quoteId),
      payment: const WalletPayment(),
      externalReference: 'order-48291',
    ),
    idempotencyKey: idempotencyKey,
  );
  if (booked.payment case MultiStopPaymentPending(:final checkoutUrl)) {
    // CHECKOUT: send your customer to checkoutUrl
  }
  final delivery = await client.getDelivery(booked.delivery.summary.id);
  if (delivery.isV2) {
    for (final stop in delivery.stops!) {
      print('${stop.kind} ${stop.status}');
    }
  }
} on RecipientPhoneRequiredException catch (e) {
  // A drop-off needs its delivery code but has no phone: e.field, e.dropoffIndex
}
```

- **Either/or:** a create books a `CreateFromQuote` (the price you were quoted) **or** a `CreateFromStops` (priced now). `CheckoutPayment` carries `callbackUrl` and `WalletPayment` carries `walletCurrency`, and `TimingScheduled` always carries its slot, so the illegal combinations (a stop option beside a `quoteId`, `callbackUrl` with `WALLET`, a `SCHEDULED` time without a `slot`) do not compile. The only runtime checks are the idempotency key (`ArgumentError`) and the money helpers.
- **Idempotency key:** the same key with another body is a 409 `IDEMPOTENCY_KEY_REUSED`, and nothing is booked. Use a new key for a new booking.
- **Delivery codes:** each drop-off completes with its recipient's code, so each needs `recipient.phone` (or `address.contactPhone`). `requireDeliveryProofCode: false` turns codes off, except when any drop-off has `payOnDelivery`. Otherwise the create is a 422 `RecipientPhoneRequiredException`. The quote checks only pay-on-delivery drops, because the code setting comes with the create.
- **One courier:** drop-offs with a different `fleetTypeId`, timing or `courier` are 400 `STOPS_INVALID_INPUT` (`e.reason`: `VEHICLES_DIFFER`, `TIMING` or `COURIERS_DIFFER`). Book them as separate deliveries.
- **Money** is `MoneyWire` (`amountMinor` is an integer string). Use `parseMinorUnits` (to `BigInt`) and `minorUnits` (from `BigInt`); never parse it as a float.
- **Reads:** `getDelivery` returns `engine`. A V2 delivery (`isV2`) has `stops` (visiting order), `planVersion` and `outcome` (`all`, `some` or `none` of the drop-offs completed, once delivered). `listDeliveries` items (`DeliveryListItem`) have `engine` and `stopCount`. Enums the server can extend (`kind`, `status`, `failedReason`, price line `code`, `routeType`, `matching`) are `String`s with constants on `DeliveryStopKind`, `DeliveryStopStatus`, `DeliveryStopFailedReason`, `PriceLineCode`, `RouteType` and `CourierMatching`.

### Storefront (sell your own store on your own site)

`client.storefront` is the Storefront API (`/api/stores`, API 3.1.0): your account's own stores only, secret key only, from your server (never ship the key in an app). Lists are `StorefrontPage<T>` (`items` and `page.nextCursor`; pass it back as `cursor`). Money is `MoneyWire` (read it with `parseMinorUnits`). These routes never take the client's display currency: pass `currency` where a call has it. A malformed `idempotencyKey`, or an empty `shopperToken`, throws `ArgumentError` before any request; a missing one is a compile error (the arguments are `required`). The shopper token travels as `X-Shopper-Token`, never in the URL, and `StorefrontShopperSession.toString()` masks it.

| Call | HTTP | Returns |
| --- | --- | --- |
| `catalogue.listStores({limit, cursor})` | `GET /api/stores` | `StorefrontPage<StorefrontStore>` |
| `catalogue.getStore(storeId)` | `GET /api/stores/{storeId}` | `StorefrontStore` |
| `catalogue.listBranches(storeId, {limit, cursor})` | `GET .../branches` | `StorefrontPage<StorefrontBranch>` |
| `catalogue.listProducts(storeId, [params])` | `GET .../products` | `StorefrontPage<StorefrontProduct>` |
| `catalogue.getProduct(storeId, idOrSlug, {currency})` | `GET .../products/{idOrSlug}` | `StorefrontProduct` |
| `catalogue.listOffers(storeId, {limit, cursor, currency})` | `GET .../offers` | `StorefrontPage<StorefrontOffer>` |
| `catalogue.syncProducts(storeId, body, {idempotencyKey})` | `POST .../products/sync` | `StorefrontProductSyncResult` |
| `stock.list(storeId, branchId, {limit, cursor})` | `GET .../branches/{branchId}/stock` | `StorefrontPage<StorefrontBranchStock>` |
| `stock.set(storeId, branchId, rows, {idempotencyKey})` | `PUT .../branches/{branchId}/stock` | `StorefrontStockPushResult` |
| `shoppers.sendCode(storeId, body)` | `POST .../shoppers/login-code` | `StorefrontLoginCodeSent` |
| `shoppers.verify(storeId, body)` | `POST .../shoppers/verify` | `StorefrontShopperSession` |
| `shoppers.me(storeId, {shopperToken, limit, cursor})` | `GET .../shoppers/me` | `StorefrontShopper` |
| `shoppers.signOut(storeId, {shopperToken})` | `POST .../shoppers/sign-out` | `void` |
| `orders.quote(storeId, body, {shopperToken})` | `POST .../quote` | `StorefrontBagQuote` |
| `orders.create(storeId, body, {shopperToken, idempotencyKey})` | `POST .../orders` | `StorefrontOrderPlaced` |
| `orders.get(storeId, orderId, {shopperToken})` | `GET .../orders/{orderId}` | `StorefrontOrder` |
| `orders.list(storeId, {updatedSince, updatedSinceText, limit, cursor})` | `GET .../orders` | `StorefrontPage<StorefrontOrderListItem>` |
| `priceOffers.bounds(storeId, item, {shopperToken})` | `GET .../price-offers/bounds` | `StorefrontPriceOfferBounds` |
| `priceOffers.make(storeId, body, {shopperToken, idempotencyKey})` | `POST .../price-offers` | `StorefrontPriceOffer` |
| `priceOffers.list(storeId, {shopperToken, limit, cursor})` | `GET .../price-offers` | `StorefrontPage<StorefrontPriceOffer>` |
| `priceOffers.get(storeId, offerId, {shopperToken})` | `GET .../price-offers/{offerId}` | `StorefrontPriceOffer` |
| `priceOffers.accept` / `counter` / `decline` / `withdraw` | `POST .../price-offers/{offerId}/...` | `StorefrontPriceOffer` |
| `returns.get(storeId, orderId, {shopperToken})` | `GET .../orders/{orderId}/return` | `StorefrontReturn` |
| `returns.quote(storeId, orderId, body, {shopperToken})` | `POST .../orders/{orderId}/return/quote` | `StorefrontReturnQuote` |
| `returns.book(storeId, orderId, body, {shopperToken, idempotencyKey})` | `POST .../orders/{orderId}/return` | `StorefrontReturn` |

A product's `condition` is `NEW`, `USED`, or null when the store has not said. In `catalogue.syncProducts`, leave it out to keep it, or send `StorefrontSyncCondition.clear` to clear it.

A store that is suspended, inactive or switched off answers `403 STORE_NOT_TRADING` (`isWaysdropException(e, 'STORE_NOT_TRADING')`). These calls still work: `catalogue.listStores`, `shoppers.me`, `shoppers.signOut`, `orders.get`, `orders.list`, `returns`, and reading price offers.

```dart
final sf = client.storefront;
const store = '0193b2f4-0000-7000-8000-00000000b001';

// Stock: send `expected` (the count you read) so a sale on Waysdrop since then is never undone.
final pushed = await sf.stock.set(
  store,
  store,
  const [StorefrontStockRow.bySku('BX-M-BLK', available: 7, expected: 5)],
  idempotencyKey: stockKey,
);
for (final row in pushed.items.where((r) => r.status == 'CONFLICT')) {
  // row.index: Waysdrop's count is now row.available; read again
}

// Sign the shopper in, quote, order.
const contact = StorefrontPhone('+2348000000000');
final sent = await sf.shoppers.sendCode(
    store, StorefrontLoginCodeRequest(contact: contact, shopperIp: ip));
final session = await sf.shoppers.verify(
    store, StorefrontVerifyRequest(contact: contact, loginId: sent.loginId, code: code));

const items = [StorefrontBagItem.variant('0193b2f4-0000-7000-8000-00000000e301', quantity: 1)];
const delivery = StorefrontDeliveryNow(
  address: StorefrontAddressInput(address: '1 Example Road, Ikeja'),
  speed: StorefrontDeliverySpeed.standard,
);
final quote = await sf.orders.quote(
  store,
  const StorefrontQuoteRequest(items: items, delivery: delivery),
  shopperToken: session.shopperToken,
);

try {
  final placed = await sf.orders.create(
    store,
    StorefrontCreateOrderRequest(
      items: items,
      delivery: delivery,
      expectedTotalMinor: quote.expectedTotalMinor,
      currency: quote.currency,
      returnUrl: 'https://shop.example/thanks',
      cancelUrl: 'https://shop.example/bag',
    ),
    shopperToken: session.shopperToken,
    idempotencyKey: checkoutKey, // one per checkout, reused on every retry
  );
  // send the shopper to placed.paymentUrl; on return, read the order: the return is not proof of payment
} on WaysdropException catch (e) {
  if (e.code == 'TOTAL_CHANGED') {
    // quote again and show the new total
  } else {
    rethrow;
  }
}
```

**Sign-in.** A `shopperToken` ends 30 minutes after its last use (`expiresAt`), and at the latest 2 hours after sign-in (`sessionEndsAt`). It never changes. Staging sends no code: it is always `000000`. When the shopper signs out of your site, end the token:

```dart
try {
  await sf.shoppers.signOut(store, shopperToken: session.shopperToken);
} on WaysdropException catch (e) {
  // SHOPPER_TOKEN_INVALID: it had ended already. Anything else: it may still work, so send it again.
  if (e.code != 'SHOPPER_TOKEN_INVALID') rethrow;
}
```

**Orders you missed.** Webhooks tell you when an order changes. If your server was down, ask for what changed since your last good read:

```dart
// A minute back, so nothing is missed. Keep it the same on every page.
final updatedSince = lastReadAt.subtract(const Duration(minutes: 1));
String? cursor;
do {
  final orders = await sf.orders.list(store,
      updatedSince: updatedSince, limit: 50, cursor: cursor);
  for (final order in orders.items) {
    await saveOrder(order); // an order can come twice: save by order.orderId
  }
  cursor = orders.page.nextCursor;
} while (cursor != null);
```

It lists the orders of the store and its branches placed with any of your account's API keys, newest first, without anything about the shopper.

**Match the payment.** `orders.create` gives a `checkoutId` and a `paymentReference`. Save them: the shopper comes back to your `returnUrl` with `?ref=<paymentReference>`, and orders carry both.

**Sell from a branch.** A product's own ids sell from the main store. To sell from a branch, quote and order with the ids of its stock row:

```dart
final stock = await sf.stock.list(store, branchId);
final row = stock.items
    .firstWhere((r) => r.sku == 'BX-M-BLK' && r.stockState != 'SOLD_OUT');
final variantId = row.branchVariantId;
final item = variantId != null
    ? StorefrontBagItem.variant(variantId, quantity: 1)
    : StorefrontBagItem.product(row.branchProductId!, quantity: 1);
final fromBranch =
    await sf.orders.quote(store, StorefrontQuoteRequest(items: [item]));
```

- **One thing per request shape:** a stock row is built with `StorefrontStockRow.bySku`, `.byVariantId` or `.byProductId` (exactly one identifier); a bag item is `StorefrontBagItem.variant` (with an optional `productId`) or `.product`; a delivery is `StorefrontDeliveryNow` (no date or slot), `StorefrontDeliveryScheduled` (needs `date` and `slot`) or `StorefrontPickup` (`branchId` and `notes` only); a sign-in contact is `StorefrontPhone` or `StorefrontEmail`. Invalid combinations cannot be written.
- **Open enums:** what the server sends back (`status`, `stockState`, error codes, ...) is a `String`, so a value the SDK does not know yet never fails a parse. Request enums (`StorefrontReturnReason`, `StorefrontDeliverySpeed`, `StorefrontSyncStatus`) are closed.
- **Row results are not errors:** `stock.set()` and `catalogue.syncProducts()` answer 200 even when rows fail; read each row's `status` and `error`.
- **Errors:** `storefrontErrorStatus` maps each `details.code` to its HTTP status (with `commonErrorStatus` for any call); `WaysdropException.code`, `.details`, `.nextStep`, `.correlationId` and `.retryAfterSeconds` carry the rest. See [Client](#client).
- **Webhooks (v2):** `storefrontWebhookEventTypes` (`product.updated`, `product.deleted`, `inventory.updated`, `offer.updated`, `store.updated`, `price_offer.updated`). After you verify the signature of the raw body, `parseStorefrontWebhookEvent(raw)` returns a sealed `StorefrontWebhookEvent` (switch over `StorefrontInventoryUpdatedEvent` and the others), and `isStorefrontWebhookEvent(decoded, 'inventory.updated')` checks the type of an already decoded event (a type check only). An `inventory.updated` id is `<branchId>:<item id>`, not a UUID. On `store.updated`, read every list in `reload` again.

### Wallet & payments

| Method                                    | HTTP                                            | Returns                   |
| ----------------------------------------- | ----------------------------------------------- | ------------------------- |
| `getWallet({currency})`                   | `GET /api/wallet`                               | `MerchantWallet`          |
| `createPaymentCheckout(body, {currency})` | `POST /api/payments/checkout`                   | `PaymentCheckoutResponse` |
| `getPaymentByExternalReference(ref)`      | `GET /api/payments/by-external-reference/{ref}` | `Map<String, dynamic>`    |

Include `externalReference` in checkout / delivery bodies for idempotent reconciliation.

```dart
final checkout = await client.createPaymentCheckout(
  {
    'amount': 10000,
    'customerEmail': 'customer@example.com',
    'externalReference': 'order-123',
  },
  currency: 'NGN',
);
final payment = await client.getPaymentByExternalReference('order-123');
```

Leave `callbackUrl` out: only Waysdrop's own pages are accepted there. After paying, the payer sees Waysdrop's own "paid" page.

Two errors to expect, both 422, and nothing was charged: `PAYMENT_UNAVAILABLE` (we can't open a payment page for this amount or country) and `TOP_UP_OVER_MAXIMUM` (too much for one payment: `e.details!['maximum']` has the most you can ask for).

### FX

| Method                              | HTTP                     | Returns                   |
| ----------------------------------- | ------------------------ | ------------------------- |
| `getExchangeRate(from, to)`         | `GET /api/exchange-rate` | `ExchangeRateResponse`    |
| `convertCurrency(amount, from, to)` | `GET /api/convert`       | `ConvertCurrencyResponse` |

---

## Webhooks

```dart
import 'dart:convert';
import 'package:waysdrop/waysdrop.dart';

final raw = utf8.encode(requestBody);
if (!verifySignature(raw, signatureHeader, apiKey)) {
  throw StateError('invalid signature');
}

final envelope = parseWebhook(raw);
if (isWebhookEvent(envelope, 'p2p.delivery.created')) {
  final trackingId = envelope.data['trackingId'];
}
```

Header: `x-waysdrop-signature`.

### Set up webhooks

A webhook is a message Waysdrop sends to your server when something happens, such as a delivery being collected. An **endpoint** is the address of yours it goes to. Set them up here or in the dashboard. Secret key only, so from your own server, never inside an app; none of these calls is billed.

| Method | HTTP | Returns |
| --- | --- | --- |
| `webhooks.listEventTypes()` | `GET /v2/webhooks/event-types` | `WebhookEventCatalogue` |
| `webhooks.createEndpoint(body)` | `POST /v2/webhooks/endpoints` | `WebhookEndpointCreated` |
| `webhooks.listEndpoints()` | `GET /v2/webhooks/endpoints` | `WebhookEndpointList` |
| `webhooks.getEndpoint(endpointId)` | `GET /v2/webhooks/endpoints/{id}` | `WebhookEndpoint` |
| `webhooks.updateEndpoint(endpointId, body)` | `PATCH /v2/webhooks/endpoints/{id}` | `WebhookEndpointUpdated` |
| `webhooks.deleteEndpoint(endpointId)` | `DELETE /v2/webhooks/endpoints/{id}` | `WebhookEndpointDeleted` |
| `webhooks.rotateSecret(endpointId, {expiresInSeconds})` | `POST /v2/webhooks/endpoints/{id}/secret/rotate` | `WebhookSecretRotated` |
| `webhooks.ping(endpointId)` | `POST /v2/webhooks/endpoints/{id}/ping` | `WebhookPingSent` |
| `webhooks.listDeliveries(endpointId, {limit, cursor, status, eventType})` | `GET /v2/webhooks/endpoints/{id}/deliveries` | `WebhookDeliveryPage` |
| `webhooks.replay(endpointId, body)` | `POST /v2/webhooks/endpoints/{id}/replay` | `WebhookReplayQueued` |
| `webhooks.getDelivery(deliveryId)` | `GET /v2/webhooks/deliveries/{id}` | `WebhookDeliveryDetail` |
| `webhooks.resendDelivery(deliveryId)` | `POST /v2/webhooks/deliveries/{id}/resend` | `WebhookDelivery` |

```dart
// 1. Add your address. Save the secret now: it is never shown again.
final created = await client.webhooks.createEndpoint(const CreateWebhookEndpoint(
  url: 'https://shop.example/webhooks/waysdrop',
  enabledEvents: ['delivery.collected', 'delivery.delivered'], // or ['*'] for everything
  description: 'Order updates',
));
await saveSecret(created.secret); // your own function

// 2. Send a test event, and see how it went.
final ping = await client.webhooks.ping(created.endpoint.id);
final delivery = await client.webhooks.getDelivery(ping.deliveryId);
print('${delivery.status} ${delivery.responseStatus} ${delivery.errorCode}'); // "pending" for the first moments
```

`createEndpoint` is not safe to repeat: every call makes an endpoint. When an answer got lost, look in `listEndpoints` first. An account can have 16.

**Your server was down?** Send the events of that time again, up to 28 days back and 7 days per call:

```dart
final to = DateTime.now();
String? nextFrom;
do {
  final queued = await client.webhooks.replay(
    created.endpoint.id,
    ReplayWebhooks(
      from: nextFrom == null ? to.subtract(const Duration(days: 1)) : null,
      fromText: nextFrom, // goes back as it came
      to: to,
      scope: WebhookReplayScope.undelivered,
    ),
  );
  nextFrom = queued.nextFrom; // not null: there is more
} while (nextFrom != null);
```

`WebhookReplayScope.undelivered` sends only what your address never accepted. Your server can still get an event twice: skip an `event.id` you already handled.

**An endpoint can switch itself off:** when your address answers 410, or accepts nothing for 3 days. `disabledReason` says why. Switch it on with `updateEndpoint(id, const UpdateWebhookEndpoint(status: WebhookEndpointStatus.enabled))`, then replay what you missed.

**Errors.** `webhookErrorStatus` lists them. When the key is refused, `e.code` is a general `UNAUTHENTICATED` or `FORBIDDEN`, and `e.reason` has the exact one, such as `API_KEY_EXPIRED`:

```dart
try {
  await client.webhooks.createEndpoint(const CreateWebhookEndpoint(
      url: 'http://shop.example/hook', enabledEvents: ['*']));
} on WaysdropException catch (e) {
  if (e.code != 'WEBHOOK_URL_INVALID') rethrow;
  print(e.reason); // NOT_HTTPS
}
```

### Webhooks v2

An endpoint sends one of two formats. **v2** endpoints (`format: 'v2'`, all new ones) carry a `Waysdrop-Signature` header and are verified with `verifyWebhookV2` / `constructWebhookEventV2`. **Legacy** endpoints carry `x-waysdrop-signature` and use `verifySignature` (above, unchanged). **Always verify the raw request body**: re-serializing JSON breaks the signature.

| Function                                                                   | Description                                                                   |
| -------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `verifyWebhookV2(rawBody, header, secrets, {toleranceSeconds, now})`       | Throws `WebhookSignatureError` unless a signature matches and `t` is fresh   |
| `constructWebhookEventV2(rawBody, header, secrets, {toleranceSeconds, now})` | The same check, then returns the parsed `WebhookEventV2`                   |

Header: `Waysdrop-Signature: t=<unix seconds>,v1=<hex>[,v1=<hex>]`, where each `v1` is lowercase hex `HMAC-SHA256(key = your endpoint secret "whsec_…", message = t + "." + rawBody)`. The timestamp is inside the MAC, so a captured request cannot be replayed once it is older than the tolerance (default 300 s either way, set with `toleranceSeconds`; `now` returns unix **seconds**, for tests). A negative tolerance throws `ArgumentError`, never a pass.

**Money on `order.*` and `payment.*`.** `total` and the other amounts are in US dollars. What the shopper pays is in `charge`, in their currency. An `order.*` object also has `checkoutId` and `paymentReference`; `client.storefront.orders.get` gives you the whole order, typed.

**Secret rotation.** After a rotate (`client.webhooks.rotateSecret`), Waysdrop signs with the new and the previous secret (one `v1` each) until the previous one expires. Pass both during the window: `[currentSecret, previousSecret]`. Null and empty entries are skipped.

`WebhookSignatureError.reason` is a `WebhookSignatureErrorReason` (`.code` is the shared string), in the order the checks run: `missingHeader`, `noSecrets`, `malformedHeader`, `timestampOutOfTolerance`, `signatureMismatch`, `invalidJson` (only from `constructWebhookEventV2`). Messages never include the body, the header or a secret. Every secret is compared with every signature in constant time.

```dart
import 'package:waysdrop/waysdrop.dart';

try {
  final event = constructWebhookEventV2(
    rawBodyBytes, // the exact bytes received
    request.headers.value(webhookV2SignatureHeader),
    [currentSecret, previousSecret],
  );
  // Delivery is at least once: skip an event.id you already handled.
  switch (event.type) {
    case 'delivery.collected':
      // event.data!['object']
      break;
    default:
      // new types are added over time
      break;
  }
} on WebhookSignatureError catch (e) {
  respond(400, e.reason.code);
}
```

---

## Types

Model classes in `package:waysdrop/waysdrop.dart`: `AccountSummary`, `PricingResponse`, `DeliveryDetail`, `WebhookEnvelope`, etc.

---

## Courier API (run a courier company)

For companies whose riders deliver on Waysdrop: get job requests, accept them, choose the rider, finish each stop. It has its own import, its own client and its own key. Nothing here uses the Partner API client.

It is for your **server**. It is plain Dart: no Flutter needed.

> **Never put a courier key in a Flutter app, a desktop app or a web page.** Anyone can copy it out of them and run your company's jobs. `CourierClient` throws on Android, iOS and the web. A rider app of your own must call your server, and your server calls Waysdrop.

```dart
import 'dart:io';

import 'package:waysdrop/courier.dart';

Future<void> main() async {
  final courier = CourierClient(
      apiKey: Platform.environment['WAYSDROP_COURIER_KEY']);
  final account = await courier.getCourierAccount();
  print('${account.company.name}, ${account.key.mode} key');
  courier.close();
}
```

The company's owner makes the key on the courier website, under **API**. **The key decides everything:** `wsc_test_…` works with practice jobs, `wsc_live_…` with real ones. Going live means changing the key, nothing else.

| Setting      | Default                    | Meaning                                                                      |
| ------------ | -------------------------- | ---------------------------------------------------------------------------- |
| `apiKey`     | required                   | Your courier key                                                             |
| `timeout`    | 30 seconds                 | How long one try may take                                                    |
| `maxRetries` | `2`                        | How often a call is sent again, when that is [safe](#retries-and-idempotency) |
| `baseUrl`    | `https://api.waysdrop.com` | Another address, for example your own test server                            |
| `httpClient` | a new `http.Client`        | Your own, for example for a proxy                                            |

### One rule for every method

A method has the name of the API's operation, and takes: **the ids in the path, then the body or the filters, then options.** So when a guide or an error says "use `getPickupCode`", that is the method. It returns the answer's `data`. Your editor shows what each method and field means.

| Work     | Methods                                                                                                                |
| -------- | ---------------------------------------------------------------------------------------------------------------------- |
| Your key | `getCourierAccount`                                                                                                    |
| Jobs     | `listJobRequests`, `acceptJob`, `declineJob`, `assignJob`, `listJobs`, `getJob`                                        |
| Stops    | `startStop`, `arriveAtStop`, `getPickupCode`, `uploadProof`, `completeStop`, `failStop`                                |
| Riders   | `listRiders`, `inviteRider`, `getRider`, `updateRider`, `removeRider`, `sendRiderLocations`                            |
| Vehicles | `listVehicleTypes`, `uploadVehiclePhoto`, `addVehicle`, `listVehicles`, `getVehicle`, `updateVehicle`, `removeVehicle` |
| Practice | `createPracticeJob`, `playPracticeEvent`, `listPracticeEvents`                                                         |

Options, on every call: `timeout`, `cancel` (a `CourierCancelToken`) and `correlationId` (your own id for the call). Writes also take `idempotencyKey`.

`UpdateVehicleRequest(clearRiderId: true)` takes a vehicle back from its rider. Leaving `riderId` out changes nothing.

### Run a practice job

With a test key you can do the whole flow alone. Nobody is rung and no money moves.

```dart
final made = await courier.createPracticeJob(
    const CreatePracticeJobRequest(scenario: PracticeScenario.simple));

// The request, with the riders who can take it.
final request = await courier.getJob(made.jobId);
if (request is! JobRequest) throw StateError('Already accepted');
final riderId = request.offers.first.riderId;

await courier.acceptJob(made.jobId, AcceptJobRequest(riderId: riderId));

// Now it is a job, with addresses, and `nextStopId` to work on.
final job = await courier.getJob(made.jobId);
if (job case Job(:final nextStopId?, :final practice?)) {
  await courier.arriveAtStop(
    nextStopId,
    ArriveAtStopRequest(
      riderId: riderId,
      location: RiderLocation(
        lat: practice.standHere.lat,
        lon: practice.standHere.lon,
        capturedAt: DateTime.now().toUtc(),
      ),
    ),
  );
}
```

[`example/courier/practice_job.dart`](example/courier/practice_job.dart) goes on to the end: the pickup code, every drop-off, and the events your system would get.

```bash
WAYSDROP_COURIER_KEY=wsc_test_... dart run example/courier/practice_job.dart three_drops
```

### Lists

A list can be read in two ways:

```dart
// Every item, as a Stream. The next page is fetched when you get there.
await for (final job in courier.listJobs(state: JobStateFilter.past)) {
  print('${job.id} ${job.status}');
}

// One page.
final result = await courier.listJobs(limit: 50).page();
final next = result.nextCursor; // null on the last page
```

Nothing is sent until you listen or ask for a page, and no more pages are asked for once you stop (`break`, `first`, `take`).

### Photos

Say what you have: `CourierFile.bytes`, `CourierFile.stream` or `CourierFile.path`. JPG, PNG, WebP or AVIF, up to 9 MB.

```dart
final proof = await courier.uploadProof(UploadProofRequest(
  riderId: riderId,
  stopId: stopId,
  kind: ProofKind.photo,
  file: const CourierFile.path('handover.jpg'),
));
await courier.completeStop(
  stopId,
  CompleteStopRequest(
      riderId: riderId, location: location, code: code, proofIds: [proof.id]),
);
```

A plain `String` is not taken, on purpose: never build a path from text a user sent you, or they could read any file on your server.

### Retries and idempotency

Every write is sent with an `Idempotency-Key`, so Waysdrop never does it twice. The client makes one for each call and uses the same one when it tries again.

| What happened                                                           | Sent again?                                                                      |
| ----------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| No connection, or no answer in time                                     | Yes                                                                              |
| `429`, or `SERVICE_BUSY`                                                | Yes                                                                              |
| `INTERNAL_ERROR`, or a `500`, `502`, `503` or `504` from a proxy        | Yes                                                                              |
| `IDEMPOTENCY_REQUEST_IN_PROGRESS`: the first try is still being handled | Yes                                                                              |
| Anything else                                                           | No. That includes `CODE_UNAVAILABLE`: the receiver has a new code, so ask for it |

The wait is `Retry-After` (or half a second), doubled each time, at most a minute, plus a random part of a second. If `Retry-After` is over a minute, you get the error at once.

To be able to repeat an action after your program restarts, save your own key with the action first. It must be new for each new action: the id of the row you saved is a good one.

```dart
await courier.acceptJob(jobId, AcceptJobRequest(riderId: riderId),
    idempotencyKey: actionId);
```

A failed write has the key it used in `idempotencyKey` of the error. When a call still fails after its retries, send the same call with that key later.

`sendRiderLocations` has no key: sending a position twice does no harm. Send `capturedAt`, so a late one is not taken for a new one.

### When a call fails

A failed call throws a `CourierError`. Switch on `code`, never on `message`:

```dart
try {
  await courier.completeStop(
      stopId,
      CompleteStopRequest(
          riderId: riderId, location: location, code: code));
} on CourierError catch (e) {
  if (e.code == CourierErrorCode.codeInvalid) {
    print('Wrong code. Tries left: ${e.details.attemptsLeft}');
  } else {
    print('${e.code}: ${e.nextStep} (${e.correlationId})');
  }
}
```

| Field               | Meaning                                                                             |
| ------------------- | ----------------------------------------------------------------------------------- |
| `code`              | The stable name. `courierErrorCodes` lists them all, with what each means           |
| `message`           | What went wrong, for people                                                         |
| `nextStep`          | What to do now                                                                      |
| `statusCode`        | The HTTP status. Null when there was no answer                                      |
| `details`           | More for your code, such as `errors` (each wrong field), `attemptsLeft` or `reason` |
| `correlationId`     | The id of this call. Log it, and send it to support                                 |
| `retryAfterSeconds` | How long to wait, when Waysdrop said so                                             |
| `idempotencyKey`    | The key of this write, to send the same action again                                |
| `operation`         | The method you called                                                               |

Some codes come from the SDK itself: `CONNECTION_FAILED`, `REQUEST_TIMED_OUT`, `UNEXPECTED_RESPONSE` (something else answered, such as a proxy) and `UPLOAD_TOO_LARGE` for a file it did not send. A mistake in the call, such as an empty id, is an `ArgumentError`, and nothing is sent. A call you stop with a `CourierCancelToken` throws `CourierCancelled`. A missing file is Dart's own `FileSystemException`. An error never contains your key.

**New values can appear.** A newer API can send a state, code or event this version does not know. States are the API's own text (`job.status == JobStatus.assigned`), so a `switch` on one needs a `default`. New kinds of job or event come as `UnknownJobOrRequest` and `UnknownCourierEvent`.

### Webhooks

This needs no API key, only the secret of your webhook address.

```dart
import 'dart:io';

import 'package:waysdrop/courier.dart';

Future<void> main() async {
  final secrets = [
    Platform.environment['WAYSDROP_WEBHOOK_SECRET'],
    // Only while you replace the secret.
    Platform.environment['WAYSDROP_WEBHOOK_SECRET_PREVIOUS'],
  ];
  // Put your HTTPS proxy in front of this.
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
  await for (final request in server) {
    await handle(request, secrets);
  }
}

Future<void> handle(HttpRequest request, List<String?> secrets) async {
  // The raw bytes, not parsed JSON. No event is near 1 MB.
  final rawBody = <int>[];
  await for (final chunk in request) {
    rawBody.addAll(chunk);
    if (rawBody.length > 1024 * 1024) break;
  }
  try {
    final event = constructCourierEvent(
        rawBody, request.headers.value(webhookV2SignatureHeader), secrets);
    // Save it in your own queue or database: the same event can come twice.
    await saveOnce(event.id, event.json);
    // Answer within 10 seconds, then do the work.
    request.response.statusCode = HttpStatus.ok;
  } on WebhookSignatureError {
    request.response.statusCode = HttpStatus.badRequest;
  }
  await request.response.close();
}

Future<void> saveOnce(String eventId, Map<String, dynamic> body) async {}
```

There are ten typed events (`courierEventTypes`), `ping` included. Each has its own class, and `data` has that event's fields. Events carry ids and states, never customer details: read the job with `getJob` and work with that. A message more than 5 minutes old is refused.

```dart
switch (event) {
  case JobRequestedEvent(:final data):
    print('New request ${data.id}');
  case JobCompletedEvent(:final data):
    print('Job ${data.id} is done');
  default: // `ping`, or a type you don't use: nothing to do
}
```

The test button on the courier website sends `ping`, a `PingEvent`. It is not about a job, and from a live address its `livemode` is `true`: answer 2xx and do nothing else. A type this version does not know still comes through, as an `UnknownCourierEvent`.

## OAuth (Sign in with Waysdrop)

Import `package:waysdrop/oauth.dart`. Client IDs: `wdo_live_<32 hex>` / `wdo_staging_<32 hex>`.

| Method                                        | Description          |
| --------------------------------------------- | -------------------- |
| `getDiscovery()`                              | OpenID configuration |
| `buildAuthorizeUrl({scope, state, pkcePair})` | Authorization URL    |
| `exchangeCode(code, {codeVerifier})`          | Code → tokens        |
| `refreshToken(refreshToken)`                  | Refresh access token |
| `revokeToken(token)`                          | Revoke token         |
| `getUserInfo(accessToken)`                    | User profile         |

PKCE: `generatePkcePair()`, `generateCodeVerifier()`, `generateCodeChallenge()`.

```dart
import 'package:waysdrop/oauth.dart';

final oauth = OAuthClient(
  clientId: 'wdo_staging_…',
  redirectUri: 'https://example.com/oauth/callback',
  clientSecret: 'wdos_…', // confidential apps only
);
final pkce = generatePkcePair();
final authorizeUrl = oauth.buildAuthorizeUrl(state: 'csrf', pkcePair: pkce);
// Redirect → on callback:
final tokens = await oauth.exchangeCode(code, codeVerifier: pkce.codeVerifier);
final user = await oauth.getUserInfo(tokens.accessToken);
```

OAuth responses are raw JSON. Errors throw `OAuthError`.

See [OAuth docs](https://www.waysdrop.com/doc/get-started/oauth) (for partners: sign in with your Waysdrop account and ask for access).

---

## License

MIT
