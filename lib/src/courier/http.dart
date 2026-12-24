// Sends calls with the key, and sends them again when that is safe.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../platform_web.dart' if (dart.library.io) '../platform_io.dart';
import '../safety.dart';
import 'contract.dart';
import 'errors.dart';
import 'files.dart';

const _liveUrl = 'https://api.waysdrop.com';
const _stagingUrl = 'https://staging-api.waysdrop.com';

const _maxUploadBytes = 9 * 1024 * 1024;

/// The longest we wait between two tries. A longer `Retry-After` is yours to
/// plan.
const _maxWaitSeconds = 60;

/// The first wait when Waysdrop named none.
const _firstWaitSeconds = 0.5;

const _sentAgain = {
  CourierErrorCode.connectionFailed,
  CourierErrorCode.requestTimedOut,
  CourierErrorCode.serviceBusy,
  CourierErrorCode.internalError,
  CourierErrorCode.idempotencyRequestInProgress,
};

/// With these and no code of ours, something in front of the API answered.
const _gatewayFailed = {500, 502, 503, 504};

final _courierKey = RegExp(r'^wsc_[A-Za-z0-9_]+$');
final _idempotencyKeyShape = RegExp(r'^[A-Za-z0-9_.:-]{1,255}$');
final _idShape = RegExp(r'^[A-Za-z0-9_-]+$');
final _delta = RegExp(r'^[0-9]{1,6}$');

/// Where the client runs. Tests replace it.
String courierPlatform = platformName;

/// Why the client will not work on [platform], or null when it will. What is
/// inside an app or a web page can be read by whoever has it. A desktop app
/// looks the same as a server from here, so the docs say it too.
String? courierRefusal(String platform) => switch (platform) {
      'web' || 'android' || 'ios' => 'CourierClient works on your server only: '
          'a courier key in an app or a web page can be taken out of it. Call '
          'Waysdrop from your own server, and have your app call that server.',
      _ => null,
    };

/// The random part of a wait, from 0 to 1. Tests replace it.
double Function() courierJitter = Random().nextDouble;

final _random = Random.secure();

/// A random UUID (version 4).
String newUuid() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// An id that goes into a path. An empty one would reach another route
/// (`/jobs/` is the list), and `..` would climb out of this one.
String pathId(String id) {
  if (_idShape.hasMatch(id)) return id;
  throw ArgumentError(
      'The id is empty or is not an id from the courier API. Is it a rider who '
      'has not accepted the invitation yet? Then `id` is null.');
}

/// Stops calls. Make one, pass it as `cancel`, and call [cancel]: the call
/// ends with a `CourierCancelled`, during a try or during the wait between two.
/// One token can stop many calls, such as all of them when your server shuts
/// down.
final class CourierCancelToken {
  final _listeners = <void Function()>{};
  bool _cancelled = false;

  /// True once [cancel] was called.
  bool get isCancelled => _cancelled;

  /// Stops every call that has this token, now and later. Calling it again
  /// does nothing.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final listener in _listeners.toList()) {
      listener();
    }
    _listeners.clear();
  }

  /// Returns what removes the listener again, so a finished call keeps nothing.
  void Function() _listen(void Function() listener) {
    if (_cancelled) {
      listener();
      return () {};
    }
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }
}

/// One call, before it is sent.
final class CourierCall {
  const CourierCall(
    this.operation,
    this.method,
    this.path, {
    this.query = const {},
    this.json,
    this.fields,
    this.file,
    this.keyed = true,
  });

  /// The method's name, for errors.
  final String operation;
  final String method;

  /// After `/api/courier`. Ids in it went through [pathId].
  final String path;
  final Map<String, String?> query;
  final Map<String, dynamic>? json;

  /// The text fields of a form, sent before [file].
  final Map<String, String>? fields;
  final CourierFile? file;

  /// False only for a write the API takes no `Idempotency-Key` for.
  final bool keyed;

  /// The same list call for the page at [cursor].
  CourierCall at(String? cursor) =>
      CourierCall(operation, method, path, query: {...query, 'cursor': cursor});
}

/// What a caller can set on one call.
final class CourierCallOptions {
  const CourierCallOptions({
    this.idempotencyKey,
    this.correlationId,
    this.timeout,
    this.cancel,
  });

  final String? idempotencyKey;
  final String? correlationId;
  final Duration? timeout;
  final CourierCancelToken? cancel;
}

/// Seconds of a delta-seconds `Retry-After` (an HTTP date is ignored).
int? retryAfterSeconds(String? header) {
  final text = header?.trim();
  return text != null && _delta.hasMatch(text) ? int.parse(text) : null;
}

/// How long to wait before the same call is sent again, or null when it must
/// not be. Sent again: no answer, no answer in time, 429, a server that failed
/// or was busy, and our own first try that is still being handled. The
/// idempotency key makes that safe. Never by status alone: `CODE_UNAVAILABLE`
/// needs a new code from the receiver, and the old one would count as a wrong
/// guess.
///
/// The wait is `Retry-After` (or half a second), doubled for each retry before
/// this one, plus [jitter] of a second so that servers don't come back
/// together.
Duration? courierRetryWait(CourierError error, int retriesDone, double jitter) {
  final again = _sentAgain.contains(error.code) ||
      error.statusCode == 429 ||
      (error.code == CourierErrorCode.unexpectedResponse &&
          _gatewayFailed.contains(error.statusCode));
  if (!again) return null;
  final first = error.retryAfterSeconds?.toDouble() ?? _firstWaitSeconds;
  if (first > _maxWaitSeconds) return null;
  final seconds =
      min<double>(first * (1 << retriesDone), _maxWaitSeconds.toDouble()) +
          jitter;
  return Duration(microseconds: (seconds * 1000000).round());
}

/// What an error of this call says about it.
typedef _Context = ({String operation, String? idempotencyKey});

/// An error with one of the SDK's own codes.
CourierError _clientError(
  _Context context,
  String code,
  String message, {
  int? statusCode,
  String? correlationId,
  int? retryAfter,
}) {
  final nextStep = switch (code) {
    CourierErrorCode.connectionFailed =>
      'Check your network, then make the call again.',
    CourierErrorCode.requestTimedOut =>
      'Make the call again, or give it a longer `timeout`.',
    _ => 'Check `baseUrl` and any proxy in between. If they are right, try '
        'again later.',
  };
  final unsure = context.idempotencyKey == null
      ? ''
      : ' The action may have happened: use the same `idempotencyKey` (it is '
          'on this error) and nothing happens twice.';
  return CourierError(
    operation: context.operation,
    idempotencyKey: context.idempotencyKey,
    code: code,
    message: message,
    nextStep: '$nextStep$unsure',
    statusCode: statusCode,
    correlationId: correlationId,
    retryAfterSeconds: retryAfter,
  );
}

/// The settings of a client and its connection. It has no `toString` of its
/// own, so printing it shows nothing of the key.
final class CourierHttp {
  CourierHttp({
    required String? apiKey,
    required String? baseUrl,
    required Duration timeout,
    required int maxRetries,
    required http.Client? httpClient,
  })  : _key = _checkKey(apiKey),
        baseUrl = _checkBaseUrl(baseUrl ??
            // Keys of our staging system work only there.
            (apiKey!.startsWith('wsc_staging_') ? _stagingUrl : _liveUrl)),
        _timeout = _checkTimeout(timeout),
        _maxRetries = _checkRetries(maxRetries),
        _client = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final String _key;
  final String baseUrl;
  final Duration _timeout;
  final int _maxRetries;
  final http.Client _client;
  final bool _ownsClient;

  /// The key's own words, never the key: it must not reach a log.
  static String _checkKey(String? key) {
    if (courierRefusal(courierPlatform) case final why?) {
      throw UnsupportedError(why);
    }
    if (key == null || key.isEmpty) {
      throw ArgumentError(
          'apiKey is missing. Make a test key on the courier website, under '
          'API, and pass it in: CourierClient(apiKey: '
          "Platform.environment['WAYSDROP_COURIER_KEY'])");
    }
    if (key.startsWith('wsp_')) {
      throw ArgumentError(
          'This is a merchant key (wsp_). The courier API needs a courier key, '
          'which starts with wsc_. Make one on the courier website, under API.');
    }
    // Only its shape: Waysdrop says exactly what is wrong with the rest. A
    // line break or space here would be repeated in the HTTP library's error.
    if (!_courierKey.hasMatch(key)) {
      throw ArgumentError(
          'This is not a courier key. It starts with wsc_test_ or wsc_live_ and '
          'has no spaces or line breaks. Copy it again.');
    }
    return key;
  }

  /// The key goes to this address, so it must be encrypted on the way.
  static String _checkBaseUrl(String text) {
    final url = parseBaseUrl(text);
    if (url == null) {
      throw ArgumentError(
          'baseUrl must be a full address, such as https://api.example.com, '
          'without ? or #');
    }
    const thisComputer = {'localhost', '127.0.0.1', '::1'};
    if (url.scheme != 'https' && !thisComputer.contains(url.host)) {
      throw ArgumentError('baseUrl must start with https://');
    }
    if (url.userInfo.isNotEmpty) {
      throw ArgumentError('baseUrl must not hold a password');
    }
    return url.toString().replaceAll(RegExp(r'/+$'), '');
  }

  static Duration _checkTimeout(Duration timeout) {
    if (timeout <= Duration.zero) {
      throw ArgumentError('timeout must be above zero');
    }
    return timeout;
  }

  static int _checkRetries(int count) {
    if (count < 0 || count > 10) {
      throw ArgumentError('maxRetries must be from 0 to 10');
    }
    return count;
  }

  void close() {
    if (_ownsClient) _client.close();
  }

  /// Sends [call], and gives what [convert] makes of the answer's `data`.
  Future<T> send<T>(
    CourierCall call,
    T Function(Object?) convert,
    CourierCallOptions options,
  ) async {
    final idempotencyKey = _idempotencyKey(call, options);
    final context = (operation: call.operation, idempotencyKey: idempotencyKey);
    final timeout = _checkTimeout(options.timeout ?? _timeout);
    final headers = _headers(options.correlationId, idempotencyKey);
    final uri = _uri(call);
    final cancel = options.cancel;
    CourierCancelled cancelled() =>
        CourierCancelled(call.operation, idempotencyKey);

    // Made once: every try sends the same bytes.
    Uint8List? body;
    if (call.file case final file?) {
      final bytes = await _readFile(file, context, cancel, cancelled);
      final boundary = 'waysdrop-${newUuid()}';
      headers['Content-Type'] = 'multipart/form-data; boundary=$boundary';
      body = _form(boundary, call.fields ?? const {}, bytes);
    } else if (call.json case final json?) {
      headers['Content-Type'] = 'application/json';
      body = utf8.encode(jsonEncode(json));
    }

    for (var retries = 0;; retries++) {
      if (cancel?.isCancelled ?? false) throw cancelled();
      try {
        final response = await _exchange(
            call.method, uri, headers, body, timeout, context, cancel);
        final data = _open(response, context, convert);
        return data;
      } on CourierError catch (error) {
        final wait = retries < _maxRetries
            ? courierRetryWait(error, retries, courierJitter())
            : null;
        if (wait == null) rethrow;
        await _pause(wait, cancel, cancelled);
      }
    }
  }

  /// One try. It ends after [timeout] even with a client that can't abort.
  Future<http.Response> _exchange(
    String method,
    Uri uri,
    Map<String, String> headers,
    Uint8List? body,
    Duration timeout,
    _Context context,
    CourierCancelToken? cancel,
  ) async {
    final abort = Completer<void>(); // tells package:http to drop the line
    final gaveUp = Completer<Never>();
    Exception? reason;
    void giveUp(Exception why) {
      if (reason != null) return;
      reason = why;
      gaveUp.completeError(why);
      abort.complete();
    }

    final request =
        http.AbortableRequest(method, uri, abortTrigger: abort.future)
          // Followed, a redirect would carry the key to another address.
          ..followRedirects = false
          ..headers.addAll(headers);
    if (body != null) request.bodyBytes = body;

    final timer = Timer(timeout, () {
      giveUp(_clientError(context, CourierErrorCode.requestTimedOut,
          'No answer within ${timeout.inMilliseconds} milliseconds.'));
    });
    void Function()? forget;
    try {
      final answer = Future.any<http.Response>([
        _client.send(request).then(http.Response.fromStream),
        gaveUp.future,
      ]);
      forget = cancel?._listen(() =>
          giveUp(CourierCancelled(context.operation, context.idempotencyKey)));
      return await answer;
    } on Exception catch (error) {
      if (reason case final why?) throw why;
      // Nothing of the error's text: it may hold the request.
      throw _clientError(context, CourierErrorCode.connectionFailed,
          'Could not reach Waysdrop${networkCode(error)}.');
    } finally {
      timer.cancel();
      forget?.call();
    }
  }

  /// Gives `data`, or throws the error the answer stands for.
  T _open<T>(
    http.Response response,
    _Context context,
    T Function(Object?) convert,
  ) {
    final status = response.statusCode;
    final headerId = _header(response, 'x-correlation-id');
    final wait = retryAfterSeconds(_header(response, 'retry-after'));
    Never unexpected(String message) => throw _clientError(
          context,
          CourierErrorCode.unexpectedResponse,
          message,
          statusCode: status,
          correlationId: headerId,
          retryAfter: wait,
        );

    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null; // not from the courier API
    }
    final ok = status >= 200 && status < 300;
    if (ok && body is Map<String, dynamic> && body.containsKey('data')) {
      try {
        return convert(body['data']);
      } on FormatException catch (error) {
        // Names the field, never the value.
        unexpected('The answer (status $status) is not what this version of '
            'the SDK can read: ${error.message}.');
      }
    }
    if (status >= 300 && status < 400) {
      unexpected('The answer is a redirect (status $status). It is not '
          'followed, because your key would go along.');
    }
    if (ok ||
        body is! Map<String, dynamic> ||
        body['details'] is! Map<String, dynamic> ||
        (body['details'] as Map<String, dynamic>)['code'] is! String) {
      // Its text is not repeated: we don't know who wrote it.
      unexpected('The answer (status $status) is not from the courier API.');
    }
    final details =
        CourierErrorDetails(body['details'] as Map<String, dynamic>);
    String textOr(Object? value, String other) =>
        value is String ? value : other;
    throw CourierError(
      operation: context.operation,
      idempotencyKey: context.idempotencyKey,
      code: details.json['code'] as String,
      message: textOr(body['message'], 'This did not work.'),
      nextStep: textOr(details.json['nextStep'],
          "See the error's code in the documentation."),
      statusCode: status,
      details: details,
      correlationId: switch (body['correlationId']) {
        final String id => id,
        _ => headerId,
      },
      retryAfterSeconds: wait ?? details.retryAfterSeconds,
    );
  }

  /// A response header by name, whatever case the HTTP client kept.
  String? _header(http.Response response, String name) {
    for (final entry in response.headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }

  String? _idempotencyKey(CourierCall call, CourierCallOptions options) {
    if (call.method == 'GET' || !call.keyed) return null;
    final key = options.idempotencyKey ?? newUuid();
    if (!_idempotencyKeyShape.hasMatch(key)) {
      throw ArgumentError(
          'idempotencyKey must be 1-255 characters of letters, digits and '
          '_ . : -');
    }
    return key;
  }

  Map<String, String> _headers(String? correlationId, String? idempotencyKey) {
    if (correlationId != null && !visibleAscii.hasMatch(correlationId)) {
      throw ArgumentError(
          'correlationId must be plain text without spaces. A UUID is best.');
    }
    return {
      'Accept': 'application/json',
      'api-key': _key,
      if (correlationId != null) 'X-Correlation-Id': correlationId,
      if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
    };
  }

  Uri _uri(CourierCall call) {
    final query = {
      for (final entry in call.query.entries)
        if (entry.value case final value?) entry.key: value
    };
    final uri = Uri.parse('$baseUrl/api/courier${call.path}');
    // An empty map would leave a bare `?` on the address.
    return query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  /// The whole file in memory, so a retry can send it again. It stops reading
  /// past 9 MB, so an endless stream can't fill the memory. O(bytes).
  Future<Uint8List> _readFile(
    CourierFile file,
    _Context context,
    CourierCancelToken? cancel,
    CourierCancelled Function() cancelled,
  ) async {
    final stream = switch (file) {
      CourierFileBytes(:final bytes) => Stream.value(bytes),
      CourierFileStream(:final stream) => stream,
      CourierFilePath(:final path) => openPath(path),
    };
    final done = Completer<Uint8List>();
    final read = BytesBuilder();
    StreamSubscription<List<int>>? subscription;
    void fail(Object error, [StackTrace? stack]) {
      if (done.isCompleted) return;
      done.completeError(error, stack);
      subscription?.cancel().ignore();
    }

    subscription = stream.listen(
      (chunk) {
        if (read.length + chunk.length <= _maxUploadBytes) {
          read.add(chunk);
          return;
        }
        fail(CourierError(
          operation: context.operation,
          idempotencyKey: context.idempotencyKey,
          code: CourierErrorCode.uploadTooLarge,
          message: 'The file is over 9 MB. It was not sent.',
          nextStep: 'Make it smaller and send it again.',
        ));
      },
      onError: fail,
      onDone: () {
        if (!done.isCompleted) done.complete(read.takeBytes());
      },
    );
    final answer = done.future;
    final forget = cancel?._listen(() => fail(cancelled()));
    try {
      return await answer;
    } finally {
      forget?.call();
    }
  }

  /// A form with the file last and without its name, which can say something
  /// about a person.
  Uint8List _form(String boundary, Map<String, String> fields, Uint8List file) {
    final form = BytesBuilder();
    void text(String part) => form.add(utf8.encode(part));
    for (final field in fields.entries) {
      text('--$boundary\r\n'
          'Content-Disposition: form-data; name="${field.key}"\r\n\r\n'
          '${field.value}\r\n');
    }
    text('--$boundary\r\n'
        'Content-Disposition: form-data; name="file"; filename="image"\r\n'
        'Content-Type: application/octet-stream\r\n\r\n');
    form.add(file);
    text('\r\n--$boundary--\r\n');
    return form.takeBytes();
  }

  /// The wait between two tries, which a cancel ends at once.
  Future<void> _pause(
    Duration wait,
    CourierCancelToken? cancel,
    CourierCancelled Function() cancelled,
  ) async {
    final done = Completer<void>();
    final timer = Timer(wait, () {
      if (!done.isCompleted) done.complete();
    });
    final paused = done.future;
    final forget = cancel?._listen(() {
      timer.cancel();
      if (!done.isCompleted) done.completeError(cancelled());
    });
    try {
      await paused;
    } finally {
      timer.cancel();
      forget?.call();
    }
  }
}
