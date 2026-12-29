import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'types.dart';

bool verifySignature(
  Uint8List rawBody,
  String? signatureHeader,
  String apiKey,
) {
  if (signatureHeader == null || signatureHeader.isEmpty) return false;
  final hmacSha256 = Hmac(sha256, utf8.encode(apiKey));
  final digest = hmacSha256.convert(rawBody);
  final expected = digest.toString();
  if (expected.length != signatureHeader.length) return false;
  var result = 0;
  for (var i = 0; i < expected.length; i++) {
    result |= expected.codeUnitAt(i) ^ signatureHeader.codeUnitAt(i);
  }
  return result == 0;
}

WebhookEnvelope parseWebhook(Uint8List rawBody) {
  final payload = jsonDecode(utf8.decode(rawBody)) as Map<String, dynamic>;
  if (!payload.containsKey('event') || !payload.containsKey('data')) {
    throw const FormatException(
        'Invalid webhook payload: expected { event, data }');
  }
  return WebhookEnvelope.fromJson(payload);
}

WebhookEnvelope parseWebhookEvent(Uint8List rawBody) => parseWebhook(rawBody);

// ------------------------------------------------------- webhooks v2
//
// Header: `Waysdrop-Signature: t=<unix seconds>,v1=<hex>[,v1=<hex>]`, where
// each `v1` is lowercase hex HMAC-SHA256(key = your endpoint secret
// "whsec_...", message = t + "." + rawBody). Verify the RAW request body,
// never a re-serialised one. Legacy endpoints (`x-waysdrop-signature`) keep
// using [verifySignature].

/// The request header that carries the v2 signature.
const webhookV2SignatureHeader = 'Waysdrop-Signature';

/// Default allowed clock difference between Waysdrop and you, in seconds.
const webhookV2DefaultToleranceSeconds = 300;

/// Why a v2 webhook was refused, in the order the checks run. The same six
/// codes in every Waysdrop SDK; [code] is the shared string.
enum WebhookSignatureErrorReason {
  missingHeader(
      'MISSING_HEADER', 'The Waysdrop-Signature header is missing or empty'),
  noSecrets('NO_SECRETS', 'No webhook signing secret is configured'),
  malformedHeader(
      'MALFORMED_HEADER', 'The Waysdrop-Signature header is malformed'),
  timestampOutOfTolerance(
    'TIMESTAMP_OUT_OF_TOLERANCE',
    'The webhook timestamp is outside the allowed tolerance',
  ),
  signatureMismatch(
    'SIGNATURE_MISMATCH',
    'No signature in the header matches the body for any configured secret',
  ),
  invalidJson('INVALID_JSON', 'The signed webhook body is not valid JSON');

  const WebhookSignatureErrorReason(this.code, this.message);

  /// e.g. `SIGNATURE_MISMATCH`.
  final String code;

  /// Fixed text: never the body, the header, a signature or a secret.
  final String message;
}

/// A v2 webhook was refused: answer the request with 400 (or 401) and do not
/// act on it.
class WebhookSignatureError implements Exception {
  const WebhookSignatureError(this.reason);

  final WebhookSignatureErrorReason reason;

  @override
  String toString() => 'WebhookSignatureError: ${reason.message}';
}

const _maxHeaderLength = 1024;
const _maxV1Signatures = 8;
const _maxTimestampDigits = 12;
const _signatureBytes = 32;

class _ParsedHeader {
  _ParsedHeader(this.timestamp, this.timestampText, this.signatures);

  final int timestamp;

  /// The `t` digits as sent: the MAC covers this text, not the integer.
  final String timestampText;
  final List<List<int>> signatures;
}

bool _isAsciiDigit(int c) => c >= 0x30 && c <= 0x39;

bool _isLowerHex(int c) => _isAsciiDigit(c) || (c >= 0x61 && c <= 0x66);

int _hexValue(int c) => _isAsciiDigit(c) ? c - 0x30 : c - 0x61 + 10;

/// `[0-9]{1,12}` over the whole string (never Unicode digits, never a newline).
bool _isTimestamp(String v) {
  if (v.isEmpty || v.length > _maxTimestampDigits) return false;
  return v.codeUnits.every(_isAsciiDigit);
}

/// The 32 bytes of a value that is exactly 64 characters of `[0-9a-f]`.
List<int>? _decodeV1(String v) {
  if (v.length != _signatureBytes * 2) return null;
  final units = v.codeUnits;
  if (!units.every(_isLowerHex)) return null;
  return List<int>.generate(
    _signatureBytes,
    (i) => (_hexValue(units[2 * i]) << 4) | _hexValue(units[2 * i + 1]),
    growable: false,
  );
}

/// `t=<1-12 digits>,v1=<64 lowercase hex>[,v1=...]`. Unknown keys (a future
/// `v2=`) and v1 values that do not match are skipped; at most the first 8
/// usable v1 values are kept. Nothing is trimmed. A header over 1024 bytes or
/// with any non-ASCII byte, a part without a key (`=` missing or first), a
/// repeated or bad `t`, no `t`, or no usable v1 is malformed. O(header length).
_ParsedHeader _parseSignatureHeader(String header) {
  const malformed =
      WebhookSignatureError(WebhookSignatureErrorReason.malformedHeader);
  if (header.length > _maxHeaderLength ||
      header.codeUnits.any((c) => c > 0x7f)) {
    throw malformed;
  }
  String? timestampText;
  final signatures = <List<int>>[];
  for (final part in header.split(',')) {
    final eq = part.indexOf('=');
    if (eq < 1) throw malformed;
    final key = part.substring(0, eq);
    final value = part.substring(eq + 1);
    if (key == 't') {
      if (timestampText != null || !_isTimestamp(value)) throw malformed;
      timestampText = value;
    } else if (key == 'v1' && signatures.length < _maxV1Signatures) {
      final sig = _decodeV1(value);
      if (sig != null) signatures.add(sig);
    }
  }
  if (timestampText == null || signatures.isEmpty) throw malformed;
  return _ParsedHeader(int.parse(timestampText), timestampText, signatures);
}

/// One secret or several (current and previous during a rotation). Empty and
/// null entries are skipped, so an unset value is NO_SECRETS, not a crash.
List<String> _usableSecrets(Object? secrets) {
  final List<Object?> list;
  if (secrets == null) {
    list = const [];
  } else if (secrets is String) {
    list = [secrets];
  } else if (secrets is List) {
    list = secrets;
  } else {
    throw ArgumentError.value(
        secrets, 'secrets', 'must be a String or a List<String?>');
  }
  final out = <String>[];
  for (final s in list) {
    if (s == null) continue;
    if (s is! String) {
      throw ArgumentError.value(s, 'secrets', 'entries must be String or null');
    }
    if (s.isNotEmpty) out.add(s);
  }
  return out;
}

/// Verifies the `Waysdrop-Signature` header of a v2 webhook against the RAW
/// request body (the exact bytes received). Throws [WebhookSignatureError] on
/// any failure; returns normally only when a v1 signature matches one of your
/// [secrets] (a `String` or a `List<String?>`; pass both current and previous
/// during a rotation) and the timestamp is within [toleranceSeconds]. [now]
/// returns unix SECONDS (not milliseconds); for tests. A negative tolerance
/// throws [ArgumentError], never a pass.
///
/// Every secret is compared with every v1 signature in constant time, with no
/// early exit. O(S * V + S * body length) for S secrets and V <= 8 signatures.
void verifyWebhookV2(
  List<int> rawBody,
  String? header,
  Object? secrets, {
  int toleranceSeconds = webhookV2DefaultToleranceSeconds,
  int Function()? now,
}) {
  if (header == null || header.isEmpty) {
    throw const WebhookSignatureError(
        WebhookSignatureErrorReason.missingHeader);
  }
  final usable = _usableSecrets(secrets);
  if (usable.isEmpty) {
    throw const WebhookSignatureError(WebhookSignatureErrorReason.noSecrets);
  }
  final parsed = _parseSignatureHeader(header);
  if (toleranceSeconds < 0) {
    throw ArgumentError.value(
        toleranceSeconds, 'toleranceSeconds', 'must be >= 0');
  }
  final nowSeconds =
      now != null ? now() : DateTime.now().millisecondsSinceEpoch ~/ 1000;
  if ((nowSeconds - parsed.timestamp).abs() > toleranceSeconds) {
    throw const WebhookSignatureError(
        WebhookSignatureErrorReason.timestampOutOfTolerance);
  }

  final signed = <int>[...utf8.encode('${parsed.timestampText}.'), ...rawBody];
  var matched = false;
  for (final secret in usable) {
    final expected = Hmac(sha256, utf8.encode(secret)).convert(signed).bytes;
    for (final sig in parsed.signatures) {
      // XOR-accumulate all 32 bytes; package:crypto has no constant-time compare.
      var diff = 0;
      for (var i = 0; i < _signatureBytes; i++) {
        diff |= expected[i] ^ sig[i];
      }
      matched = (diff == 0) || matched;
    }
  }
  if (!matched) {
    throw const WebhookSignatureError(
        WebhookSignatureErrorReason.signatureMismatch);
  }
}

/// A verified v2 event. [json] is the whole body; the getters read the common
/// fields and are null when the body lacks them or holds another type (the
/// body is signed by Waysdrop, so no further shape check is made). [type] is
/// not checked against a list: Waysdrop adds types over time, so keep a
/// default branch when you switch on it. Dedupe on [id]; drop an event whose
/// [sequence] is lower than one already applied for the same
/// `data.object.object` + `data.object.id`.
///
/// On `order.*` and `payment.*`, `total` and the other amounts are in US
/// dollars; what the shopper pays is in `charge`, in their currency.
class WebhookEventV2 {
  const WebhookEventV2(this.json);

  final Map<String, dynamic> json;

  String? get id => _string('id');
  String? get type => _string('type');
  String? get apiVersion => _string('apiVersion');
  String? get createdAt => _string('createdAt');
  bool? get livemode =>
      json['livemode'] is bool ? json['livemode'] as bool : null;
  int? get sequence => json['sequence'] is int ? json['sequence'] as int : null;
  String? get accountId {
    final account = json['account'];
    return account is Map && account['id'] is String
        ? account['id'] as String
        : null;
  }

  /// `{"object": {...}, "previous": {...}}`; read `data['object']['object']`
  /// for the kind of object.
  Map<String, dynamic>? get data {
    final d = json['data'];
    return d is Map<String, dynamic> ? d : null;
  }

  String? _string(String key) =>
      json[key] is String ? json[key] as String : null;
}

/// Verifies the signature (as [verifyWebhookV2]), then parses the body as a
/// [WebhookEventV2]. A signed body that is invalid UTF-8, starts with a BOM,
/// is not a JSON object, or holds NaN or Infinity throws
/// [WebhookSignatureErrorReason.invalidJson]. The signature is checked first.
WebhookEventV2 constructWebhookEventV2(
  List<int> rawBody,
  String? header,
  Object? secrets, {
  int toleranceSeconds = webhookV2DefaultToleranceSeconds,
  int Function()? now,
}) {
  verifyWebhookV2(rawBody, header, secrets,
      toleranceSeconds: toleranceSeconds, now: now);
  const invalid =
      WebhookSignatureError(WebhookSignatureErrorReason.invalidJson);
  // dart:convert's UTF-8 decoder silently drops a leading BOM, so refuse it here.
  final hasBom = rawBody.length >= 3 &&
      rawBody[0] == 0xef &&
      rawBody[1] == 0xbb &&
      rawBody[2] == 0xbf;
  if (hasBom) throw invalid;
  try {
    final decoded = jsonDecode(utf8.decode(rawBody));
    if (decoded is Map<String, dynamic>) return WebhookEventV2(decoded);
  } on FormatException {
    throw invalid;
  }
  throw invalid;
}

/// Who brings a delivery: `data['object']['method']` of a `delivery.*` event.
/// With [store] the store brings the order itself: `courier` is null and
/// `delivery.assigned` is not sent. It is null on a store order not accepted
/// yet, one the shopper collects, or one from before this field. The list can
/// grow.
abstract final class DeliveryMethod {
  static const courier = 'courier';
  static const warehouse = 'warehouse';
  static const store = 'store';
}
