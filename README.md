# waysdrop (Dart / Flutter)

Official Waysdrop SDK for Dart 3.5+ and Flutter.

Partner API (`/api/*`), webhook helpers, and **OAuth** (Sign in with Waysdrop) in `package:waysdrop/oauth.dart`.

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

Errors throw `WaysdropException` (`statusCode`, `message`, `details`, `quota`, `path`, `retryAfterSeconds`, `code`, `field`, `reason`). A 422 `RECIPIENT_PHONE_REQUIRED` throws the subclass `RecipientPhoneRequiredException`.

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
    print('${e.statusCode} ${e.code} ${e.field} ${e.reason} ${e.message}');
  }
}
```

`code` is `details.code` (`multiStopErrorStatus` lists the multi-stop codes with their status), `field` and `reason` are `details.field` and `details.reason`, and `retryAfterSeconds` comes from `Retry-After`. New codes can appear: fall back on `statusCode`.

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

### Deliveries

| Method                                    | HTTP                           | Returns                  |
| ----------------------------------------- | ------------------------------ | ------------------------ |
| `createDeliveryRequest(body, {currency, idempotencyKey})` | `POST /api/request`            | `CreateDeliveryResponse` |
| `cancelDeliveryRequest(deliveryId)`       | `POST /api/request/:id/cancel` | `CancelDeliveryResponse` |
| `listDeliveries({params})`                | `GET /api/deliveries`          | `ListDeliveriesResponse` |
| `getDelivery(deliveryId, {currency})`     | `GET /api/deliveries/:id`      | `DeliveryDetail`         |

To make a retry of a create safe, pass one `idempotencyKey` per delivery and send the same key on every retry: a repeat returns the first delivery and charges nothing again.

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

// 3. Book it within 15 minutes. One idempotency key per booking; reuse it on every retry.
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
| `orders.quote(storeId, body, {shopperToken})` | `POST .../quote` | `StorefrontBagQuote` |
| `orders.create(storeId, body, {shopperToken, idempotencyKey})` | `POST .../orders` | `StorefrontOrderPlaced` |
| `orders.get(storeId, orderId, {shopperToken})` | `GET .../orders/{orderId}` | `StorefrontOrder` |
| `priceOffers.bounds(storeId, item, {shopperToken})` | `GET .../price-offers/bounds` | `StorefrontPriceOfferBounds` |
| `priceOffers.make(storeId, body, {shopperToken, idempotencyKey})` | `POST .../price-offers` | `StorefrontPriceOffer` |
| `priceOffers.list(storeId, {shopperToken, limit, cursor})` | `GET .../price-offers` | `StorefrontPage<StorefrontPriceOffer>` |
| `priceOffers.get(storeId, offerId, {shopperToken})` | `GET .../price-offers/{offerId}` | `StorefrontPriceOffer` |
| `priceOffers.accept` / `counter` / `decline` / `withdraw` | `POST .../price-offers/{offerId}/...` | `StorefrontPriceOffer` |
| `returns.get(storeId, orderId, {shopperToken})` | `GET .../orders/{orderId}/return` | `StorefrontReturn` |
| `returns.quote(storeId, orderId, body, {shopperToken})` | `POST .../orders/{orderId}/return/quote` | `StorefrontReturnQuote` |
| `returns.book(storeId, orderId, body, {shopperToken, idempotencyKey})` | `POST .../orders/{orderId}/return` | `StorefrontReturn` |

A store that is suspended, inactive or switched off answers `403 STORE_NOT_TRADING` on every call except `catalogue.listStores()` (`isWaysdropException(e, 'STORE_NOT_TRADING')`).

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

- **One thing per request shape:** a stock row is built with `StorefrontStockRow.bySku`, `.byVariantId` or `.byProductId` (exactly one identifier); a bag item is `StorefrontBagItem.variant` (with an optional `productId`) or `.product`; a delivery is `StorefrontDeliveryNow` (no date or slot), `StorefrontDeliveryScheduled` (needs `date` and `slot`) or `StorefrontPickup` (`branchId` and `notes` only); a sign-in contact is `StorefrontPhone` or `StorefrontEmail`. Invalid combinations cannot be written.
- **Open enums:** what the server sends back (`status`, `stockState`, error codes, ...) is a `String`, so a value the SDK does not know yet never fails a parse. Request enums (`StorefrontReturnReason`, `StorefrontDeliverySpeed`, `StorefrontSyncStatus`) are closed.
- **Row results are not errors:** `stock.set()` and `catalogue.syncProducts()` answer 200 even when rows fail; read each row's `status` and `error`.
- **Errors:** `storefrontErrorStatus` maps each `details.code` to its HTTP status; `WaysdropException.code`, `.details` and `.retryAfterSeconds` (a 429) carry the rest.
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

### Webhooks v2

An endpoint sends one of two formats. **v2** endpoints (managed under `/v2/webhooks/*`) carry a `Waysdrop-Signature` header and are verified with `verifyWebhookV2` / `constructWebhookEventV2`. **Legacy** endpoints carry `x-waysdrop-signature` and use `verifySignature` (above, unchanged). **Always verify the raw request body**: re-serializing JSON breaks the signature.

| Function                                                                   | Description                                                                   |
| -------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `verifyWebhookV2(rawBody, header, secrets, {toleranceSeconds, now})`       | Throws `WebhookSignatureError` unless a signature matches and `t` is fresh   |
| `constructWebhookEventV2(rawBody, header, secrets, {toleranceSeconds, now})` | The same check, then returns the parsed `WebhookEventV2`                   |

Header: `Waysdrop-Signature: t=<unix seconds>,v1=<hex>[,v1=<hex>]`, where each `v1` is lowercase hex `HMAC-SHA256(key = your endpoint secret "whsec_…", message = t + "." + rawBody)`. The timestamp is inside the MAC, so a captured request cannot be replayed once it is older than the tolerance (default 300 s either way, set with `toleranceSeconds`; `now` returns unix **seconds**, for tests). A negative tolerance throws `ArgumentError`, never a pass.

**Secret rotation.** After a rotate, Waysdrop signs with the new and the previous secret (one `v1` each) until the previous one expires. Pass both during the window: `[currentSecret, previousSecret]`. Null and empty entries are skipped.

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

See [OAuth docs](https://docs.waysdrop.com/get-started/oauth).

---

## License

MIT
