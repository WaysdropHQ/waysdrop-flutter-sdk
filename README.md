# waysdrop (Dart / Flutter)

Official Waysdrop **Partner API** SDK for Dart 3.5+ and Flutter.

```bash
dart pub add waysdrop
```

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

API keys infer base URL: `wsp_staging_` → staging, `wsp_live_` → production. Errors throw `WaysdropException`.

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
| `createDeliveryRequest(body, {currency})` | `POST /api/request`            | `CreateDeliveryResponse` |
| `cancelDeliveryRequest(deliveryId)`       | `POST /api/request/:id/cancel` | `CancelDeliveryResponse` |
| `listDeliveries({params})`                | `GET /api/deliveries`          | `ListDeliveriesResponse` |
| `getDelivery(deliveryId, {currency})`     | `GET /api/deliveries/:id`      | `DeliveryDetail`         |

`listDeliveries` accepts a `Map<String, String>` with keys like `status`, `search`, `page`, `limit`.

### Wallet & payments

| Method                                    | HTTP                          | Returns                   |
| ----------------------------------------- | ----------------------------- | ------------------------- |
| `getWallet({currency})`                   | `GET /api/wallet`             | `MerchantWallet`          |
| `createPaymentCheckout(body, {currency})` | `POST /api/payments/checkout` | `PaymentCheckoutResponse` |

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

---

## Types

Model classes in `package:waysdrop/waysdrop.dart`: `AccountSummary`, `PricingResponse`, `DeliveryDetail`, `WebhookEnvelope`, etc.

---

## License

MIT
