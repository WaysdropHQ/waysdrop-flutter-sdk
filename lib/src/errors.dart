/// `details.code` values the multi-stop routes return (API 3.0.0), with
/// their HTTP status. The API adds codes over time: match on these, and fall
/// back on [WaysdropException.statusCode] for any other.
const multiStopErrorStatus = <String, int>{
  'STOPS_INVALID_INPUT': 400,
  'DELIVERY_PRICING_BLOCKED': 400,
  'IDEMPOTENCY_KEY_REQUIRED': 400,
  'IDEMPOTENCY_KEY_INVALID': 400,
  'INSUFFICIENT_FUNDS': 402,
  'API_KEY_SCOPE_REQUIRED': 403,
  'QUOTE_NOT_FOUND': 404,
  'QUOTE_CONSUMED': 409,
  'QUOTE_STALE': 409,
  'CHECKOUT_LINK_UNAVAILABLE': 409,
  'IDEMPOTENCY_KEY_REUSED': 409,
  'IDEMPOTENCY_REQUEST_IN_PROGRESS': 409,
  'IDEMPOTENCY_RESPONSE_UNAVAILABLE': 409,
  'QUOTE_EXPIRED': 410,
  'TOO_MANY_STOPS': 422,
  'PACKAGE_REFS_INVALID': 422,
  'PACKAGE_NOT_FOUND': 422,
  'ADDRESS_NOT_FOUND': 422,
  'ADDRESS_OUT_OF_SERVICE_AREA': 422,
  'ADDRESS_PIN_MISMATCH': 422,
  'TIME_WINDOW_INFEASIBLE': 422,
  'ROUTE_UNREACHABLE': 422,
  'CAPACITY_EXCEEDED': 422,
  'PRICING_UNAVAILABLE': 422,
  'PACKAGE_TOO_HEAVY_FOR_TYPE': 422,
  'PACKAGE_TYPE_VEHICLE_NOT_ALLOWED': 422,
  'PACKAGE_TYPES_INCOMPATIBLE': 422,
  'NO_EQUIPPED_COURIERS': 422,
  'POD_UNAVAILABLE': 422,
  'PAYMENT_METHOD_UNAVAILABLE': 422,
  'RECIPIENT_PHONE_REQUIRED': 422,
  'MAPS_UPSTREAM_UNAVAILABLE': 503,
};

/// `details.code` values the Storefront routes return (API 3.1.0), with their
/// HTTP status. A code shared with [multiStopErrorStatus] has the same status
/// in both. Row results of a stock push or a product sync are not errors: read
/// each row's `status`. `STORE_NOT_TRADING` (a store that is suspended,
/// inactive or switched off) comes back from every catalogue, stock and
/// product-sync call except `listStores`.
const storefrontErrorStatus = <String, int>{
  'CONTACT_REQUIRED': 400,
  'IDEMPOTENCY_KEY_INVALID': 400,
  'IDEMPOTENCY_KEY_REQUIRED': 400,
  'INVALID_CURSOR': 400,
  'LOGIN_CODE_INVALID': 400,
  'STOPS_INVALID_INPUT': 400,
  'SHOPPER_TOKEN_INVALID': 401,
  'INSUFFICIENT_FUNDS': 402,
  'PASSWORD_LOGIN_REQUIRED': 403,
  'PHONE_REQUIRED': 403,
  'STORE_NOT_TRADING': 403,
  'BRANCH_NOT_FOUND': 404,
  'ORDER_NOT_FOUND': 404,
  'PRICE_OFFER_NOT_FOUND': 404,
  'PRODUCT_NOT_FOUND': 404,
  'QUOTE_NOT_FOUND': 404,
  'STORE_NOT_FOUND': 404,
  'IDEMPOTENCY_KEY_REUSED': 409,
  'IDEMPOTENCY_REQUEST_IN_PROGRESS': 409,
  'IDEMPOTENCY_RESPONSE_UNAVAILABLE': 409,
  'INSUFFICIENT_STOCK': 409,
  'PRICE_OFFER_CHANGED': 409,
  'PRICE_OFFER_IN_USE': 409,
  'PRICE_OFFER_UNAVAILABLE': 409,
  'RETURN_FEE_DUE': 409,
  'RETURN_IN_APP': 409,
  'RETURN_NOT_ELIGIBLE': 409,
  'RETURN_TERMS_CHANGED': 409,
  'TOTAL_CHANGED': 409,
  'QUOTE_EXPIRED': 410,
  'ADDRESS_PIN_MISMATCH': 422,
  'ADDRESS_REQUIRED': 422,
  'CURRENCY_UNAVAILABLE': 422,
  'DELIVERY_OPTIONS_INVALID': 422,
  'ITEM_REQUIRED': 422,
  'PAYMENT_UNAVAILABLE': 422,
  'PICKUP_BRANCH_MISMATCH': 422,
  'POD_UNAVAILABLE': 422,
  // 409 when the offer has ended or its reply time is over, 400 for a malformed
  // amount, reason or note.
  'PRICE_OFFER_REFUSED': 422,
  'RETURN_URL_NOT_ALLOWED': 422,
  'LOGIN_RATE_LIMITED': 429,
  'PRICE_OFFER_LIMIT': 429,
  'PROMO_RATE_LIMITED': 429,
  'QUOTE_RATE_LIMITED': 429,
  'PAYMENT_START_FAILED': 503,
};

/// `details.reason` of RECIPIENT_PHONE_REQUIRED.
const dropCodeUnreachable = 'DROP_CODE_UNREACHABLE';

const _recipientPhoneRequired = 'RECIPIENT_PHONE_REQUIRED';

class WaysdropException implements Exception {
  WaysdropException(
    this.message, {
    required this.statusCode,
    this.details,
    this.quota,
    this.path,
    this.retryAfterSeconds,
  });

  final String message;
  final int statusCode;
  final Map<String, dynamic>? details;
  final Map<String, dynamic>? quota;
  final String? path;

  /// From the `Retry-After` header (429, 409 IDEMPOTENCY_REQUEST_IN_PROGRESS)
  /// when the API sent delta-seconds; null otherwise.
  final int? retryAfterSeconds;

  /// The API's machine-readable code from `details.code` (e.g.
  /// PACKAGE_SIZE_REMOVED), or null.
  String? get code {
    final code = details?['code'];
    return code is String ? code : null;
  }

  /// `details.field`: the request field at fault (e.g.
  /// `dropoffs[2].recipient.phone`), or null.
  String? get field {
    final field = details?['field'];
    return field is String ? field : null;
  }

  /// `details.reason`: a finer machine reason (e.g. DROP_CODE_UNREACHABLE,
  /// COURIERS_DIFFER), or null.
  String? get reason {
    final reason = details?['reason'];
    return reason is String ? reason : null;
  }

  @override
  String toString() => 'WaysdropException: $message (status $statusCode)';
}

final _dropoffIndex = RegExp(r'^dropoffs\[(\d+)\]');

/// 422 RECIPIENT_PHONE_REQUIRED: a drop-off that is completed only with its
/// delivery code has no phone to send the code to. Add `recipient.phone` to
/// that drop-off, or create with `requireDeliveryProofCode: false` when no
/// drop-off has `payOnDelivery`. Nothing was charged.
class RecipientPhoneRequiredException extends WaysdropException {
  RecipientPhoneRequiredException(
    super.message, {
    required super.statusCode,
    super.details,
    super.quota,
    super.path,
    super.retryAfterSeconds,
  });

  /// `dropoffs[i].recipient.phone`; `dropoffs.recipient.phone` when the API
  /// names none.
  @override
  String get field => super.field ?? 'dropoffs.recipient.phone';

  /// Index into your `dropoffs`, or null when [field] names none.
  int? get dropoffIndex {
    final match = _dropoffIndex.firstMatch(field);
    return match == null ? null : int.parse(match.group(1)!);
  }
}

final _retryAfter = RegExp(r'^[0-9]{1,6}$');

/// The exception for an API error body: a [RecipientPhoneRequiredException]
/// for that code, else a [WaysdropException]. [retryAfter] is the
/// `Retry-After` header value; an HTTP-date is ignored. O(1).
WaysdropException waysdropExceptionFrom(
  Map<String, dynamic> body, {
  required int statusCode,
  String? reasonPhrase,
  String? retryAfter,
}) {
  final message =
      body['message']?.toString() ?? reasonPhrase ?? 'request failed';
  // A proxy's JSON need not have our shapes: a part of another kind is left out.
  T? part<T>(String key) => switch (body[key]) {
        final T value => value,
        _ => null,
      };
  final status = part<int>('statusCode') ?? statusCode;
  final details = part<Map<String, dynamic>>('details');
  final quota = part<Map<String, dynamic>>('quota');
  final path = part<String>('path');
  final seconds = retryAfter != null && _retryAfter.hasMatch(retryAfter.trim())
      ? int.parse(retryAfter.trim())
      : null;
  return details?['code'] == _recipientPhoneRequired
      ? RecipientPhoneRequiredException(message,
          statusCode: status,
          details: details,
          quota: quota,
          path: path,
          retryAfterSeconds: seconds)
      : WaysdropException(message,
          statusCode: status,
          details: details,
          quota: quota,
          path: path,
          retryAfterSeconds: seconds);
}

/// True when [e] is a [WaysdropException], optionally with this [code].
bool isWaysdropException(Object e, [String? code]) =>
    e is WaysdropException && (code == null || e.code == code);

enum ApiKeyType { secret, public }

final _secretKeyPattern = RegExp(r'^wsp_(live|staging)_[a-f0-9]{64}$');
final _publicKeyPattern = RegExp(r'^wsp_pub_(live|staging)_[a-f0-9]{64}$');

ApiKeyType inferKeyType(String apiKey) {
  if (_publicKeyPattern.hasMatch(apiKey)) return ApiKeyType.public;
  if (_secretKeyPattern.hasMatch(apiKey)) return ApiKeyType.secret;
  throw ArgumentError(
    'Invalid API key format. Expected wsp_live_/wsp_staging_ or wsp_pub_live_/wsp_pub_staging_ with 64 hex chars.',
  );
}

void validateApiKey(String apiKey) {
  if (!_secretKeyPattern.hasMatch(apiKey) &&
      !_publicKeyPattern.hasMatch(apiKey)) {
    throw ArgumentError(
      'Invalid API key format. Expected wsp_live_/wsp_staging_ or wsp_pub_live_/wsp_pub_staging_ with 64 hex chars.',
    );
  }
}

String inferBaseUrl(String apiKey) {
  if (apiKey.contains('_staging_')) {
    return 'https://staging-api.waysdrop.com';
  }
  if (apiKey.contains('_live_')) {
    return 'https://api.waysdrop.com';
  }
  return 'https://staging-api.waysdrop.com';
}
