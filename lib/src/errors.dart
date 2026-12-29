import 'courier/contract.dart' show FieldError;
import 'courier/errors.dart' show CourierErrorDetails;

/// `details.code` values any `/api/*` call can return, with their HTTP status:
/// the request can't be read, the key is refused, a limit is reached, or
/// Waysdrop is busy. [WaysdropException.nextStep] says what to do about a
/// refused key, a limit, `SERVICE_BUSY` and `MAINTENANCE`. On
/// [WaysdropClient.webhooks] these codes are in [WaysdropException.reason]
/// instead: see [webhookErrorStatus].
const commonErrorStatus = <String, int>{
  // A field is wrong: see [WaysdropException.errors].
  'VALIDATION_FAILED': 400,
  'API_KEY_MISSING': 401,
  'API_KEY_WRONG_HEADER': 401,
  'API_KEY_MALFORMED': 401,
  'API_KEY_WRONG_TYPE': 401,
  'API_KEY_INVALID': 401,
  'API_KEY_WRONG_ENVIRONMENT': 401,
  'API_KEY_IP_NOT_ALLOWED': 401,
  'API_BILLING_UNPAID': 402,
  'API_KEY_INACTIVE': 403,
  'API_KEY_EXPIRED': 403,
  // Waysdrop suspended a store of this account: contact support. The same key
  // works again afterwards.
  'API_KEY_STORE_SUSPENDED': 403,
  'API_KEY_ORIGIN_NOT_ALLOWED': 403,
  // 401 on a route that takes no public key at all.
  'API_KEY_PUBLIC_NOT_ALLOWED': 403,
  'API_KEY_ROUTE_NOT_ALLOWED': 403,
  'SECRET_KEY_IN_BROWSER': 403,
  // The next two: change the request. Sending it again does not help.
  'PAYLOAD_TOO_LARGE': 413,
  'UNSUPPORTED_MEDIA_TYPE': 415,
  'QUOTA_EXCEEDED': 429,
  'RATE_LIMITED': 429,
  // Maintenance, or read-only for calls that change something. Nothing was
  // done: send it again after `retryAfterSeconds`.
  'MAINTENANCE': 503,
  // The problem is on our side. Keep the key and the shopper token, and try
  // again, with the same idempotency key.
  'SERVICE_BUSY': 503,
};

/// `details.code` values only [WaysdropClient.createDeliveryRequest] returns.
const deliveryRequestErrorStatus = <String, int>{
  'PAYMENT_METHOD_NOT_SUPPORTED': 422,
  'DELIVERY_TYPE_NOT_SUPPORTED': 422,
};

/// `details.code` values [WaysdropClient.resendCollectionLink] returns.
const collectionLinkErrorStatus = <String, int>{
  // Not one of your deliveries.
  'DELIVERY_NOT_FOUND': 404,
  // No courier yet: the link is sent by itself once one takes the delivery.
  'COLLECTION_NOT_READY': 409,
  // Nothing to send. `details['reason']`: `FINISHED`, `NO_LINK_USED` or
  // `NO_CONTACT`.
  'COLLECTION_LINK_NOT_NEEDED': 409,
  // 1 a minute and 5 a day per pickup. `retryAfterSeconds` says how
  // long to wait.
  'COLLECTION_LINK_LIMIT': 429,
};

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
  // We don't know this `currency`. Nothing was created or charged.
  'CURRENCY_UNAVAILABLE': 422,
  // No payment page for this amount or country. Nothing was created or charged.
  'PAYMENT_UNAVAILABLE': 422,
  'RECIPIENT_PHONE_REQUIRED': 422,
  'MAPS_UPSTREAM_UNAVAILABLE': 503,
};

/// `details.code` values [WaysdropClient.createPaymentCheckout] returns.
const paymentErrorStatus = <String, int>{
  // No payment page for this amount or country. Nothing was charged.
  'PAYMENT_UNAVAILABLE': 422,
  // Too much for one payment: `details['maximum']['charge']` is the most the
  // payer can pay now.
  'TOP_UP_OVER_MAXIMUM': 422,
};

/// `details.code` values [WaysdropClient.cancelDeliveryRequest] returns.
const cancelDeliveryErrorStatus = <String, int>{
  // The courier has collected it, or it has ended.
  'DELIVERY_NOT_CANCELLABLE': 409,
};

/// `details.code` values of [WaysdropClient.webhooks], with their HTTP status.
/// The general ones come first. For a refused key or a limit
/// [WaysdropException.reason] says exactly what is wrong, with a code of
/// [commonErrorStatus] such as `API_KEY_EXPIRED`.
const webhookErrorStatus = <String, int>{
  // An id is not a UUID, or the body can't be read.
  'BAD_REQUEST': 400,
  'INVALID_CURSOR': 400,
  // A field is wrong: see [WaysdropException.errors].
  'VALIDATION_FAILED': 400,
  // The key is missing, wrong or a public one: see `reason`.
  'UNAUTHENTICATED': 401,
  // Unpaid API usage: top up your merchant wallet.
  'HTTP_402': 402,
  // The key can't be used now: see `reason`.
  'FORBIDDEN': 403,
  'RATE_LIMITED': 429,
  'INTERNAL_ERROR': 500,
  'SERVICE_UNAVAILABLE': 503,
  'WEBHOOK_DELIVERY_NOT_FOUND': 404,
  'WEBHOOK_ENDPOINT_NOT_FOUND': 404,
  // It is being sent right now: look at it again in a moment.
  'WEBHOOK_DELIVERY_IN_FLIGHT': 409,
  // Switch the endpoint on first: `updateEndpoint` with
  // `status: WebhookEndpointStatus.enabled`.
  'WEBHOOK_ENDPOINT_DISABLED': 409,
  // You have `details['max']` endpoints: delete one first.
  'WEBHOOK_ENDPOINT_LIMIT': 409,
  // Only an endpoint that is `legacy` already can be sent the format `legacy`.
  'WEBHOOK_FORMAT_LEGACY_ONLY': 409,
  // A `legacy` endpoint is always sent every event. Move it to `v2` to choose.
  'WEBHOOK_LEGACY_EVENTS_FIXED': 409,
  // `details['types']` names the ones we don't know.
  'WEBHOOK_EVENT_TYPE_UNKNOWN': 422,
  // `from` must be before `to`, at most 7 days before it and 28 days ago.
  'WEBHOOK_REPLAY_RANGE_INVALID': 422,
  // We can't send to this address: `reason` says why, such as `NOT_HTTPS`.
  'WEBHOOK_URL_INVALID': 422,
  // 5 pings a minute per endpoint.
  'WEBHOOK_PING_RATE_LIMITED': 429,
};

/// `details.code` values the Storefront routes return (API 3.1.0), with their
/// HTTP status. The codes any call can return are in [commonErrorStatus]. A
/// code shared with [multiStopErrorStatus] has the same status in both, except
/// `PRICING_UNAVAILABLE`: 422 on deliveries, 503 here. A code with a second
/// status says so, so read [WaysdropException.statusCode] from the answer.
///
/// Row results of a stock push or a product sync are not errors: read each
/// row's `status`. A store that is suspended, inactive or switched off answers
/// `STORE_NOT_TRADING`, but `catalogue.listStores`, `shoppers.me`,
/// `shoppers.signOut`, `orders.get`, `orders.list`, `returns` and reading
/// price offers still work.
const storefrontErrorStatus = <String, int>{
  'CONTACT_REQUIRED': 400,
  'IDEMPOTENCY_KEY_INVALID': 400,
  'IDEMPOTENCY_KEY_REQUIRED': 400,
  'INVALID_CURSOR': 400,
  // Choose another date or slot. 409 on an order whose slot ends before the
  // store opens.
  'INVALID_DELIVERY_SLOT': 400,
  // The variant or the add-ons are not right for the product.
  'INVALID_OPTIONS': 400,
  'LOGIN_CODE_INVALID': 400,
  // Take the code (`details['promoCode']`) out. 409 when it stopped working
  // while the order was placed.
  'PROMO_INVALID': 400,
  'STOPS_INVALID_INPUT': 400,
  'SHOPPER_TOKEN_INVALID': 401,
  'INSUFFICIENT_FUNDS': 402,
  // The next five: Waysdrop refuses this account a sign-in on your site. Don't
  // send another code.
  'ACCOUNT_BANNED': 403,
  // `details['restorableUntil']` when the account can still be brought back.
  'ACCOUNT_CLOSED': 403,
  'ACCOUNT_UNAVAILABLE': 403,
  'IDENTITY_BLOCKED': 403,
  'PASSWORD_LOGIN_REQUIRED': 403,
  'PHONE_REQUIRED': 403,
  'STORE_NOT_TRADING': 403,
  'BRANCH_NOT_FOUND': 404,
  'ORDER_NOT_FOUND': 404,
  'PRICE_OFFER_NOT_FOUND': 404,
  'PRODUCT_NOT_FOUND': 404,
  'QUOTE_NOT_FOUND': 404,
  'STORE_NOT_FOUND': 404,
  // A flash deal in the bag has ended, is over the shopper's limit, or has sold
  // out: quote again.
  'FLASH_ENDED': 409,
  'FLASH_LIMIT_REACHED': 409,
  'FLASH_SOLD_OUT': 409,
  'IDEMPOTENCY_KEY_REUSED': 409,
  'IDEMPOTENCY_REQUEST_IN_PROGRESS': 409,
  'IDEMPOTENCY_RESPONSE_UNAVAILABLE': 409,
  // `details['stores']` names the short lines and what is left.
  'INSUFFICIENT_STOCK': 409,
  // The shopper owns or works for this store.
  'OWN_STORE_PURCHASE': 409,
  'PRICE_OFFER_CHANGED': 409,
  'PRICE_OFFER_IN_USE': 409,
  'PRICE_OFFER_UNAVAILABLE': 409,
  // An item or variant is not on sale, or has no price, now: quote again
  // without it.
  'PRODUCT_UNAVAILABLE': 409,
  // Two of the codes can't be used together.
  'PROMO_CONFLICT': 409,
  'RETURN_FEE_DUE': 409,
  'RETURN_IN_APP': 409,
  'RETURN_NOT_ELIGIBLE': 409,
  'RETURN_TERMS_CHANGED': 409,
  // The seller takes no orders now: quote again.
  'STORE_UNAVAILABLE': 409,
  'TOTAL_CHANGED': 409,
  // A failed order retried after more than 2 hours: quote again and use a new
  // idempotency key.
  'CHECKOUT_SESSION_EXPIRED': 410,
  'QUOTE_EXPIRED': 410,
  // We could not find the address in an area we serve: check it, or use
  // another one.
  'ADDRESS_NOT_FOUND': 422,
  // We don't serve the country of the address, or the shopper's own when there
  // is none. Trying again doesn't help.
  'ADDRESS_OUT_OF_SERVICE_AREA': 422,
  'ADDRESS_PIN_MISMATCH': 422,
  'ADDRESS_REQUIRED': 422,
  // The items are sold by more than 10 branches: split them into separate
  // orders.
  'CHECKOUT_STORE_LIMIT': 422,
  'CURRENCY_UNAVAILABLE': 422,
  'DELIVERY_OPTIONS_INVALID': 422,
  // We can't deliver this bag to this address.
  'DELIVERY_UNAVAILABLE': 422,
  'ITEM_REQUIRED': 422,
  // Return quote: an item is too heavy to be sent back with us.
  'PACKAGE_TOO_HEAVY_FOR_TYPE': 422,
  'PAYMENT_UNAVAILABLE': 422,
  // Sign-in: we don't text numbers of this country. Let the shopper sign in
  // with an email.
  'PHONE_COUNTRY_UNAVAILABLE': 422,
  'PICKUP_BRANCH_MISMATCH': 422,
  // This store's orders can't be collected: use DELIVERY.
  'PICKUP_UNAVAILABLE': 422,
  // 409 when it was switched off since the quote.
  'POD_UNAVAILABLE': 422,
  // 409 when the offer has ended or its reply time is over, 400 for a malformed
  // amount, reason or note.
  'PRICE_OFFER_REFUSED': 422,
  'RETURN_URL_NOT_ALLOWED': 422,
  // Return quote: no road joins the shopper and the store.
  'ROUTE_UNREACHABLE': 422,
  // The address is farther than the store delivers.
  'STORE_OUT_OF_RANGE': 422,
  'LOGIN_RATE_LIMITED': 429,
  // `details['limit']` says which limit. `TOO_MANY_LIVE` has no wait: an open
  // offer must be answered or withdrawn first.
  'PRICE_OFFER_LIMIT': 429,
  'PROMO_RATE_LIMITED': 429,
  'QUOTE_RATE_LIMITED': 429,
  // The address could not be looked up: try again.
  'MAPS_UPSTREAM_UNAVAILABLE': 503,
  'PAYMENT_START_FAILED': 503,
  // No price or exchange rate right now: try again in a moment. 422 on
  // deliveries and return quotes: the route can't be priced.
  'PRICING_UNAVAILABLE': 503,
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
    this.correlationId,
  });

  final String message;
  final int statusCode;
  final Map<String, dynamic>? details;
  final Map<String, dynamic>? quota;
  final String? path;

  /// From the `Retry-After` header (429, 503 `SERVICE_BUSY` and
  /// `MAINTENANCE`, 409 IDEMPOTENCY_REQUEST_IN_PROGRESS) when the API sent
  /// delta-seconds; null otherwise.
  final int? retryAfterSeconds;

  /// The id of this call: the body's `correlationId`, else the
  /// `X-Correlation-Id` header. Log it, and send it to Waysdrop support.
  final String? correlationId;

  /// What is wrong with a `VALIDATION_FAILED` request, one entry per problem.
  /// Empty on any other error, and when no single field is to blame (a body
  /// that is not JSON): [message] says what is.
  List<FieldError> get errors =>
      CourierErrorDetails(details ?? const {}).errors;

  /// `details.nextStep`: what to do now, for you and your team. Don't show it
  /// to a shopper.
  String? get nextStep {
    final nextStep = details?['nextStep'];
    return nextStep is String ? nextStep : null;
  }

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
    super.correlationId,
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
/// `Retry-After` header value; an HTTP-date is ignored. [correlationId] is the
/// `X-Correlation-Id` header, used when the body names none. O(1).
WaysdropException waysdropExceptionFrom(
  Map<String, dynamic> body, {
  required int statusCode,
  String? reasonPhrase,
  String? retryAfter,
  String? correlationId,
}) {
  final message =
      body['message']?.toString() ?? reasonPhrase ?? 'request failed';
  // A proxy's JSON need not have our shapes: a part of another kind is left out.
  T? part<T>(String key) => switch (body[key]) {
        final T value => value,
        _ => null,
      };
  final status = part<int>('statusCode') ?? statusCode;
  var details = part<Map<String, dynamic>>('details');
  // `/v2/*` lists the wrong fields beside `details`, and has the quota in it.
  final topErrors = part<List<dynamic>>('errors');
  if (topErrors != null && details?['errors'] == null) {
    details = {...?details, 'errors': topErrors};
  }
  final detailsQuota = details?['quota'];
  final quota = part<Map<String, dynamic>>('quota') ??
      (detailsQuota is Map<String, dynamic> ? detailsQuota : null);
  final path = part<String>('path');
  final callId = part<String>('correlationId') ?? correlationId;
  final seconds = retryAfter != null && _retryAfter.hasMatch(retryAfter.trim())
      ? int.parse(retryAfter.trim())
      : null;
  return details?['code'] == _recipientPhoneRequired
      ? RecipientPhoneRequiredException(message,
          statusCode: status,
          details: details,
          quota: quota,
          path: path,
          retryAfterSeconds: seconds,
          correlationId: callId)
      : WaysdropException(message,
          statusCode: status,
          details: details,
          quota: quota,
          path: path,
          retryAfterSeconds: seconds,
          correlationId: callId);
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
