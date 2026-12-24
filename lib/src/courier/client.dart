import 'package:http/http.dart' as http;

import 'contract.dart';
import 'http.dart';
import 'json_read.dart';
import 'pages.dart';

part 'operations.dart';

/// Runs your courier company's Waysdrop jobs from your own server.
///
/// ```dart
/// final courier = CourierClient(
///     apiKey: Platform.environment['WAYSDROP_COURIER_KEY']);
/// final account = await courier.getCourierAccount();
/// print(account.company.name);
/// ```
///
/// Every method has the name of the API's operation, and takes, in this order:
/// the ids in the path, then the body or the filters, then options. It gives
/// you the answer's `data`, or fails with a [CourierError].
///
/// **Never ship the key in an app or a web page**: anyone could copy it out.
/// This client refuses to run on the web, Android and iOS. A desktop app must
/// not hold it either: every app calls your own server instead.
///
/// Options, on every call: `timeout` (for one try), `cancel` (a
/// [CourierCancelToken]) and `correlationId` (your own id for the call). Writes
/// also take `idempotencyKey`: for 24 hours the same key never acts twice. The
/// client makes one for you and uses it again on its own retries; pass your
/// own, saved with the action, to repeat a call after your program restarts.
final class CourierClient with _Operations {
  /// [apiKey] is the key from the courier website, under API. It decides
  /// everything: `wsc_test_...` works with practice jobs, `wsc_live_...` with
  /// real ones.
  ///
  /// [baseUrl] is another address for the API, for example a test server of
  /// your own: `https`, or this computer. [timeout] is how long one try may
  /// take. [maxRetries] is how often a call is sent again when that is safe (0
  /// turns it off). [httpClient] is your own `http.Client`, for example one
  /// that goes through a proxy; you close it yourself.
  ///
  /// Throws an [ArgumentError] for a missing or wrong key or setting, without
  /// repeating the key, and an [UnsupportedError] on the web, Android and iOS.
  CourierClient({
    required String? apiKey,
    String? baseUrl,
    Duration timeout = const Duration(seconds: 30),
    int maxRetries = 2,
    http.Client? httpClient,
  }) : _http = CourierHttp(
          apiKey: apiKey,
          baseUrl: baseUrl,
          timeout: timeout,
          maxRetries: maxRetries,
          httpClient: httpClient,
        );

  @override
  final CourierHttp _http;

  /// Closes the connections the client made. A program that does not call it
  /// can stay open a few seconds longer.
  void close() => _http.close();

  /// Never the key.
  @override
  String toString() => 'CourierClient(${_http.baseUrl})';
}
