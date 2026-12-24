# Changelog

## 2.5.0 (API 3.1.0) - unreleased

- **Courier API** as `CourierClient` in `package:waysdrop/courier.dart`, for a courier company's own server (plain Dart, no Flutter): all 29 operations under their API names, typed requests and answers, lists as a `Stream`, safe retries with idempotency keys, `CourierError` with a code and a next step, photo uploads and `constructCourierEvent` for the nine webhook events. A courier key (`wsc_`) must never be in an app; the client refuses to run on Android, iOS and the web. See the README and `example/courier/practice_job.dart`.
- **Safer existing clients** (`WaysdropClient`, Storefront, `OAuthClient`). Redirects are not followed (one would have carried your key or the shopper token to the other address); a 3xx now throws with its status. An answer that is not JSON throws `WaysdropException` / `OAuthError` with the status, not a `FormatException` with the page's text. The time limit covers the whole answer, not only its first line. A token with a space or line break (`shopperToken`, `accessToken`, `clientSecret`) throws `ArgumentError` before anything is sent, without repeating it. An id that is empty, `.` or `..` throws `ArgumentError`, and a `/` in an id stays part of the id: before, either could send your key to another route. A `baseUrl` or `issuer` that no call could be sent to throws `ArgumentError` when the client is made.
- Needs `http` 1.5.0 or newer.
- **Price offers in the Storefront API.** `storefront.priceOffers`: `bounds`, `make`, `list`, `get`, `accept`, `counter`, `decline`, `withdraw`. A signed-in shopper offers your store a lower price on a product whose `takesPriceOffers` is true. Every call takes `shopperToken`; those that change something also take `idempotencyKey` and need a phone sign-in. Your store answers in Waysdrop.
- **Buy at the agreed price.** `priceOfferId` on the items of `orders.quote` and `orders.create`, when the offer's `canOrder` is true. It is sold at the agreed price or refused (`PRICE_OFFER_UNAVAILABLE`), never at the full price instead. Quote lines and order items have `priceSource` (`LIST`, `OFFER`, `PRICE_OFFER`) and `priceOfferId`.
- **Webhook `price_offer.updated`**: `StorefrontPriceOfferUpdatedEvent`. A `switch` over every event subclass needs the new case.
- New error codes: `PRICE_OFFER_NOT_FOUND`, `PRICE_OFFER_CHANGED`, `PRICE_OFFER_REFUSED`, `PRICE_OFFER_LIMIT`, `PRICE_OFFER_UNAVAILABLE`, `PRICE_OFFER_IN_USE`.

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
