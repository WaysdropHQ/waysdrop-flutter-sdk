# waysdrop

Official Waysdrop Partner API SDK for Dart and Flutter.

## Install

```yaml
dependencies:
    waysdrop: ^1.0.0
```

## Quickstart

```dart
import 'package:waysdrop/waysdrop.dart';

final client = WaysdropClient(
  apiKey: Platform.environment['WAYSDROP_API_KEY']!,
  displayCurrency: 'NGN',
);
final account = await client.getAccount();
client.close();
```

## Webhooks

```dart
import 'package:waysdrop/waysdrop.dart';

if (!verifySignature(rawBody, signatureHeader, apiKey)) {
  return Response(statusCode: 401);
}
final event = parseWebhook(rawBody);
```

## License

MIT
