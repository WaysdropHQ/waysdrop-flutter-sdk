/// The Waysdrop Courier API: run your courier company's jobs from your own
/// server. Get job requests, accept them, send a rider, finish each stop.
///
/// ```dart
/// import 'package:waysdrop/courier.dart';
/// ```
///
/// Start with [CourierClient]. Webhooks are checked with
/// `constructCourierEvent`. It is plain Dart (no Flutter), for your server:
/// a courier key must never be in an app or a web page.
library;

export 'src/courier/client.dart';
export 'src/courier/contract.dart';
export 'src/courier/errors.dart';
export 'src/courier/events.dart';
export 'src/courier/files.dart';
export 'src/courier/http.dart' show CourierCancelToken;
export 'src/courier/pages.dart' show CourierList, CourierPage;
export 'src/money.dart' show parseMinorUnits;
export 'src/multi_stop.dart' show MoneyWire;
export 'src/webhooks.dart'
    show
        WebhookSignatureError,
        WebhookSignatureErrorReason,
        webhookV2DefaultToleranceSeconds,
        webhookV2SignatureHeader;
