# Changelog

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
