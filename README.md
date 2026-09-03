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

Errors throw `WaysdropException`.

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
