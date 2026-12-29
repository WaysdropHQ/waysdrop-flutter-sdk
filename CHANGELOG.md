# Changelog

## Unreleased

Nothing you wrote for 2.6.0 has to change.

- **Who brings a delivery.** `delivery.*` webhooks have a new field, `method`: `courier`, `warehouse`, `store`, or null (a store order not accepted yet, one the shopper collects, or one from before the field). With `store`, the store brings the order itself: `courier` is null and `delivery.assigned` is not sent. New values can be added, so keep a default branch. Constants: `DeliveryMethod.courier`, `.warehouse`, `.store`, for `event.data!['object']['method']`.

## 2.6.0 (API 3.1.0) - 2026-12-29

Nothing you wrote for 2.5.0 has to change.

- **Set up webhooks from code.** `client.webhooks`: `listEventTypes`, `createEndpoint`, `listEndpoints`, `getEndpoint`, `updateEndpoint`, `deleteEndpoint`, `rotateSecret`, `ping`, `listDeliveries`, `getDelivery`, `resendDelivery` and `replay`. Choose which address of yours gets which events, see what was sent, and send it again up to 28 days back. Secret key only, from your server; none of it is billed.
- **Upload package photos.** `client.uploadImages(files)` takes 1 to 7 images (`ImageFile.bytes`, `.stream` or `.path`) and gives back an address for each, to use as a package's `image`. A file over 9 MB, a HEIC photo, or a file that is not an image throws `ArgumentError` before anything is sent.
- **An idempotency key used again with another body is refused.** The API now answers 409 `IDEMPOTENCY_KEY_REUSED` on `createDeliveryRequest` too, as on `createMultiStopDelivery`, and nothing is created or charged. Before, it gave the first delivery back. To retry, send the same body with the same key. For a new delivery, use a new key.
- **New error codes.** `API_KEY_STORE_SUSPENDED` in `commonErrorStatus`; `PAYMENT_UNAVAILABLE` and `CURRENCY_UNAVAILABLE` in `multiStopErrorStatus` (`createDeliveryRequest` returns them too). New lists: `paymentErrorStatus` (`TOP_UP_OVER_MAXIMUM`, `PAYMENT_UNAVAILABLE`), `cancelDeliveryErrorStatus` and `webhookErrorStatus`.
- `errors` and `quota` of a `WaysdropException` are also filled where the API sends them in the other of its two places, as on `client.webhooks`.
- **New or used.** `condition` on Storefront products and on `catalogue.syncProducts`: `NEW`, `USED` or null (`StorefrontSyncCondition.clear` clears it).
- `credit` on `createPaymentCheckout`: what your wallet gets when the payment is made.
- Fields the API already took, in the maps you send: `pinSource`, `gpsAccuracyM`, `gpsFixAt`, `landmark` and `deliveryInstructions` on an origin or destination; `courierIds`; `packageType` and `items` on `getPricing`. `isStale` and `fromSnapshot` on display amounts.
- Docs: leave `callbackUrl` out. Only Waysdrop's own pages are accepted there.

## 2.5.0 (API 3.1.0) - 2026-12-24

2.2.0, 2.3.0 and 2.4.0 were not published on their own; their changes are in 2.5.0.

- **Courier API** as `CourierClient` in `package:waysdrop/courier.dart`, for a courier company's own server (plain Dart, no Flutter): all 29 operations under their API names, typed requests and answers, lists as a `Stream`, safe retries with idempotency keys, `CourierError` with a code and a next step, photo uploads and `constructCourierEvent` for the ten webhook events. A courier key (`wsc_`) must never be in an app; the client refuses to run on Android, iOS and the web. See the README and `example/courier/practice_job.dart`.
- **Safer existing clients** (`WaysdropClient`, Storefront, `OAuthClient`). Redirects are not followed (one would have carried your key or the shopper token to the other address); a 3xx now throws with its status. An answer that is not JSON throws `WaysdropException` / `OAuthError` with the status, not a `FormatException` with the page's text. The time limit covers the whole answer, not only its first line. A token with a space or line break (`shopperToken`, `accessToken`, `clientSecret`) throws `ArgumentError` before anything is sent, without repeating it. An id that is empty, `.` or `..` throws `ArgumentError`, and a `/` in an id stays part of the id: before, either could send your key to another route. A `baseUrl` or `issuer` that no call could be sent to throws `ArgumentError` when the client is made.
- Needs `http` 1.5.0 or newer.
- **Price offers in the Storefront API.** `storefront.priceOffers`: `bounds`, `make`, `list`, `get`, `accept`, `counter`, `decline`, `withdraw`. A signed-in shopper offers your store a lower price on a product whose `takesPriceOffers` is true. Every call takes `shopperToken`; those that change something also take `idempotencyKey` and need a phone sign-in. Your store answers in Waysdrop.
- **Buy at the agreed price.** `priceOfferId` on the items of `orders.quote` and `orders.create`, when the offer's `canOrder` is true. It is sold at the agreed price or refused (`PRICE_OFFER_UNAVAILABLE`), never at the full price instead. Quote lines and order items have `priceSource` (`LIST`, `OFFER`, `PRICE_OFFER`) and `priceOfferId`.
- **Webhook `price_offer.updated`**: `StorefrontPriceOfferUpdatedEvent`. A `switch` over every event subclass needs the new case.
- New error codes: `PRICE_OFFER_NOT_FOUND`, `PRICE_OFFER_CHANGED`, `PRICE_OFFER_REFUSED`, `PRICE_OFFER_LIMIT`, `PRICE_OFFER_UNAVAILABLE`, `PRICE_OFFER_IN_USE`.
- **Send the pickup link again.** `client.resendCollectionLink(deliveryId)` sends the pickup contact a new link to confirm the courier's code (1 a minute, 5 a day per pickup). `collectionLinkErrorStatus` has its error codes.
- **Your orders, without a shopper.** `storefront.orders.list(storeId, {updatedSince, limit, cursor})`: the orders of a store and its branches placed with any of your API keys, newest first. Use `updatedSince` (or `updatedSinceText`) to catch up after your server was down.
- **Sign a shopper out.** `storefront.shoppers.signOut(storeId, {shopperToken})` ends the token at once.
- **How long a sign-in lasts.** A shopper token ends 30 minutes after its last use, at the latest 2 hours after sign-in: `expiresAt` and `sessionEndsAt` on `shoppers.verify` and `shoppers.me`.
- **Sell from a branch.** Stock rows have `branchProductId` and `branchVariantId`: quote and order with them.
- **Match payments.** `checkoutId` and `paymentReference` on placed orders, order lists and orders.
- **Clearer errors.** `WaysdropException` has `errors` (each wrong field of a `VALIDATION_FAILED`), `nextStep` and `correlationId`. `commonErrorStatus` lists the codes any `/api/*` call can return: a missing, wrong or expired key, limits, `PAYLOAD_TOO_LARGE`, `UNSUPPORTED_MEDIA_TYPE`, `MAINTENANCE` and `SERVICE_BUSY`. `storefrontErrorStatus` has every code a quote, an order, a sign-in or a price offer can answer; `PRICING_UNAVAILABLE` is 503 there, and 422 on deliveries and return quotes. `deliveryRequestErrorStatus` has the two codes only `createDeliveryRequest` returns.
- **`createDeliveryRequest` answers are typed further:** `engine`, `payment` (`DeliveryRequestPayment`) and `quote.total`. `payment.method` is how the delivery was paid; a retry leaves it out when you owed nothing.
- **Deprecated:** `WalletDebitFx.source` on `createMultiStopDelivery`. It is still sent; don't use it.
- Also new on Storefront answers: `closedUntil` on stores and branches, `closedUntil` and `closedUntilLabel` on a quote's `opening`, `lon` on a branch's `location`, `kind` on a quote's offers and progress, and the refund states `DECLINED` and `NEEDS_SUPPORT`.
- Docs: `STORE_NOT_TRADING` does not stop reads of orders, returns, price offers and `shoppers.me`.

## 2.4.0 (API 3.1.0) - 2026-12-23

- **Safe retries on `createDeliveryRequest`.** The optional `idempotencyKey` sends `Idempotency-Key` on `POST /api/request`. Use one per delivery and send the same key on every retry: a repeat returns the first delivery and charges nothing again. Never reuse a key for another delivery. The key is `^[A-Za-z0-9_.:-]{1,255}$`, checked before any request, as on the other calls. Calls without a key are unchanged, and every one of them creates a delivery. A malformed key throws `ArgumentError`.

## 2.3.0 (API 3.1.0) - 2026-12-21

- **Webhooks v2 verification.** `verifyWebhookV2(rawBody, header, secrets, {toleranceSeconds, now})` checks the `Waysdrop-Signature` header (`t=<unix s>,v1=<hex>[,v1=…]`, HMAC-SHA256 over `t + "." + rawBody`) with a constant-time compare, accepts any `v1` against any of your secrets (rotation), and refuses a timestamp more than 300 s (default) from now. `constructWebhookEventV2` does the same and returns the parsed `WebhookEventV2`.
- `WebhookSignatureError` with `reason: WebhookSignatureErrorReason` (`missingHeader`, `noSecrets`, `malformedHeader`, `timestampOutOfTolerance`, `signatureMismatch`, `invalidJson`; `.code` gives the spec's six codes).
- Tested against the spec vectors (`fixtures/webhooks/v2/signature.json`) and vectors made with the server's own signer. The legacy `verifySignature` (`x-waysdrop-signature`) is unchanged.

## 2.2.0 (API 3.1.0)

- **Storefront API** as `client.storefront`, grouped as `catalogue` (stores, branches, products, offers, product sync), `stock` (read, and set with `expected`), `shoppers` (sign-in code, verify, `me`), `orders` (quote, create, get) and `returns` (get, quote, book). Request and response types are `Storefront...` classes (a stock row, a bag item, a delivery and a sign-in contact are factories or sealed classes, so only valid shapes exist; server enums are open `String`s).
- The shopper token is passed per call (`shopperToken`, sent as `X-Shopper-Token`; `StorefrontShopperSession.toString()` masks it); an empty one throws `ArgumentError` before any request. `stock.set()`, `catalogue.syncProducts()`, `orders.create()` and `returns.book()` need an `idempotencyKey`, checked the same way.
- `storefrontErrorStatus` (each Storefront `details.code` with its HTTP status). A store that is suspended, inactive or switched off is `403 STORE_NOT_TRADING` on every call except `catalogue.listStores()`.
- Storefront webhook v2 types: `storefrontWebhookEventTypes`, the sealed `StorefrontWebhookEvent`, `parseStorefrontWebhookEvent()` and `isStorefrontWebhookEvent()`.
- Docs: `expected` on a stock row is compared with the listed `available` (min(product, variant) for a variant capped by its product), read under the lock, and a `CONFLICT` row carries that current figure. The offers list holds only live offers your store pays for (audiences `EVERYONE` and `PAST_BUYERS`), so a page can be short.

## 2.1.0 (API 3.0.0)

- **Multi-stop deliveries:** `quoteMultiStopDelivery(body)` (`POST /api/deliveries/quote`) and `createMultiStopDelivery(body, {idempotencyKey, currency})` (`POST /api/deliveries`, `Idempotency-Key` required and checked before any request). Strict sealed request types: `CreateSource` (`CreateFromQuote` **or** `CreateFromStops`), `MultiStopPaymentInput` (`WalletPayment` with `walletCurrency` or `CheckoutPayment` with `callbackUrl`), `DeliveryTiming` (`TimingScheduled` always with a slot) and a `CourierChoice` that requires each mode's id.
- **Typed errors:** `RecipientPhoneRequiredException` (422 `RECIPIENT_PHONE_REQUIRED`, with `field`, `reason` and `dropoffIndex`), `multiStopErrorStatus`, `isWaysdropException(e, code)`, and `WaysdropException.field`, `.reason` and `.retryAfterSeconds` (from `Retry-After`).
- **Money:** `MoneyWire` / `MoneyInput` in integer minor units (strings), with `parseMinorUnits` (to `BigInt`) and `minorUnits` (from `BigInt`).
- **Reads:** `DeliveryDetail` gains `engine`, and on V2 `stops` (`DeliveryStop`, the same object as `delivery.stop.*` webhooks), `planVersion` and `outcome` (`isV2`). **Breaking:** `ListDeliveriesResponse.data` is now `List<DeliveryListItem>` (the summary the API returns, with `engine` and `stopCount`); it was typed as `List<DeliveryDetail>`. `getDelivery` percent-encodes the id.
- **Type fixes to match the server:** constants for `DeliveryType` (`P2P`, `ORDER`, `ERRAND`), `RouteType` (`INTER_CITY`, `INTER_STATE`, `INTER_REGION`, `INTER_COUNTRY`, `INTER_CONTINENT`) and `DeliveryStatus` (the server's thirteen values). The existing `String` fields keep their type.

## 2.0.0 (API 3.0.0)

- **Breaking:** `DeliveryPackage.size` is removed (the API answers a body carrying `size` with `400 PACKAGE_SIZE_REMOVED`).
- `PackageWeightInput` / `PackageWeightUnit` for the package body's `weight` (required on create) and `DeliveryPackage.weightDetail`.
- `WaysdropException.code`: the API's machine-readable code from `details.code`.

## 1.1.0

- OAuth entrypoint `package:waysdrop/oauth.dart`

## 1.0.1

- Comprehensive README with full API reference and examples

## 1.0.0

- Initial release: Partner API client (18 endpoints) + webhook verify/parse
- Typed Dart models for all Partner API responses and webhooks
