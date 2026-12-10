# Changelog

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
