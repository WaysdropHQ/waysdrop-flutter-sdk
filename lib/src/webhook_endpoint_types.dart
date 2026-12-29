// Types of webhook setup (`client.webhooks`, `/v2/webhooks`), the same as the
// Node SDK's `src/webhook-endpoints.ts`.
//
// - A field the API sends as `null` is nullable. An optional request field is
//   left out of the JSON when unset.
// - What the server sends back is open: `String`, so a value this SDK does not
//   know yet never fails a parse. Request enums are closed.

import 'json.dart';
import 'storefront_types.dart' show StorefrontPageInfo;

List<String> _strings(Object? v) =>
    (v as List).cast<String>().toList(growable: false);

// ---------------------------------------------------------------- endpoints

/// `v2`: signed with the endpoint's own secret. `legacy`: the old
/// `{ event, data }` format, only on endpoints made from an API key's old
/// webhook address. New endpoints are always `v2`.
enum WebhookEndpointFormat {
  v2('v2'),
  legacy('legacy');

  const WebhookEndpointFormat(this.wire);
  final String wire;
}

enum WebhookEndpointStatus {
  enabled('enabled'),
  disabled('disabled');

  const WebhookEndpointStatus(this.wire);
  final String wire;
}

/// About the signing secret, never the secret itself.
class WebhookSecretInfo {
  const WebhookSecretInfo({
    required this.prefix,
    required this.createdAt,
    required this.previousExpiresAt,
  });

  /// Its first 10 characters, to tell two secrets apart.
  final String prefix;
  final String createdAt;

  /// Until when the secret before it still signs; null when it doesn't.
  final String? previousExpiresAt;

  factory WebhookSecretInfo.fromJson(Map<String, dynamic> json) =>
      WebhookSecretInfo(
        prefix: json['prefix'] as String,
        createdAt: json['createdAt'] as String,
        previousExpiresAt: json['previousExpiresAt'] as String?,
      );
}

/// An address of yours that Waysdrop sends events to.
class WebhookEndpoint {
  const WebhookEndpoint({
    required this.id,
    required this.url,
    required this.description,
    required this.enabledEvents,
    required this.apiVersion,
    required this.format,
    required this.status,
    required this.disabledReason,
    required this.disabledAt,
    required this.livemode,
    required this.apiKeyId,
    required this.secret,
    required this.failingSince,
    required this.lastSuccessAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String url;
  final String? description;

  /// Event types, or `*` for every event.
  final List<String> enabledEvents;

  /// The version of the event bodies: `2026-11-25`.
  final String apiVersion;

  /// `v2` or `legacy` (open).
  final String format;

  /// `enabled` or `disabled` (open).
  final String status;

  /// Who switched it off. `manual`: you did. `gone`: your address answered
  /// 410. `failing`: your address accepted nothing for 3 days (open).
  final String? disabledReason;
  final String? disabledAt;

  /// true on the live API, false on staging.
  final bool livemode;

  /// The key a `legacy` endpoint belongs to; null on `v2`.
  final String? apiKeyId;

  /// Null on a `legacy` endpoint that has no secret.
  final WebhookSecretInfo? secret;

  /// Since when every attempt failed; null after a success.
  final String? failingSince;
  final String? lastSuccessAt;
  final String createdAt;
  final String updatedAt;

  factory WebhookEndpoint.fromJson(Map<String, dynamic> json) =>
      WebhookEndpoint(
        id: json['id'] as String,
        url: json['url'] as String,
        description: json['description'] as String?,
        enabledEvents: _strings(json['enabledEvents']),
        apiVersion: json['apiVersion'] as String,
        format: json['format'] as String,
        status: json['status'] as String,
        disabledReason: json['disabledReason'] as String?,
        disabledAt: json['disabledAt'] as String?,
        livemode: json['livemode'] as bool,
        apiKeyId: json['apiKeyId'] as String?,
        secret: castData(json['secret'], WebhookSecretInfo.fromJson),
        failingSince: json['failingSince'] as String?,
        lastSuccessAt: json['lastSuccessAt'] as String?,
        createdAt: json['createdAt'] as String,
        updatedAt: json['updatedAt'] as String,
      );
}

class CreateWebhookEndpoint {
  const CreateWebhookEndpoint({
    required this.url,
    required this.enabledEvents,
    this.description,
    this.apiVersion,
  });

  /// `https`, reachable from the internet, on port 443 or 1024 to 65535,
  /// without a user name or password. At most 2048 characters.
  final String url;

  /// 1 to 40: event types, or `*` for every event, also the ones Waysdrop adds
  /// later. `ping` can't be chosen: it is only sent by `webhooks.ping`.
  final List<String> enabledEvents;

  /// A note for your team, at most 280 characters.
  final String? description;

  /// Left out: the newest version.
  final String? apiVersion;

  Map<String, dynamic> toJson() => {
        'url': url,
        'enabledEvents': enabledEvents,
        if (description != null) 'description': description,
        if (apiVersion != null) 'apiVersion': apiVersion,
      };
}

/// What to change. A field left out stays as it is.
class UpdateWebhookEndpoint {
  const UpdateWebhookEndpoint({
    this.url,
    this.description,
    this.removeDescription = false,
    this.enabledEvents,
    this.apiVersion,
    this.format,
    this.status,
  });

  final String? url;

  /// An empty text changes nothing. To remove it, use [removeDescription].
  final String? description;

  /// Removes the note; wins over [description].
  final bool removeDescription;

  /// Replaces the whole list.
  final List<String>? enabledEvents;
  final String? apiVersion;

  /// [WebhookEndpointFormat.v2] moves a `legacy` endpoint to the new format.
  /// There is no way back.
  final WebhookEndpointFormat? format;

  /// [WebhookEndpointStatus.disabled] also cancels what was waiting to be sent.
  final WebhookEndpointStatus? status;

  Map<String, dynamic> toJson() => {
        if (url != null) 'url': url,
        if (description != null) 'description': description,
        if (removeDescription) 'description': null,
        if (enabledEvents != null) 'enabledEvents': enabledEvents,
        if (apiVersion != null) 'apiVersion': apiVersion,
        if (format != null) 'format': format!.wire,
        if (status != null) 'status': status!.wire,
      };
}

class WebhookEndpointCreated {
  const WebhookEndpointCreated({required this.endpoint, required this.secret});

  final WebhookEndpoint endpoint;

  /// `whsec_...`: checks the signature. Save it now: it is never shown again.
  final String secret;

  factory WebhookEndpointCreated.fromJson(Map<String, dynamic> json) =>
      WebhookEndpointCreated(
        endpoint: castData(json['endpoint'], WebhookEndpoint.fromJson)!,
        secret: json['secret'] as String,
      );

  @override
  String toString() =>
      'WebhookEndpointCreated(endpoint: ${endpoint.id}, secret: ***)';
}

class WebhookEndpointUpdated {
  const WebhookEndpointUpdated({required this.endpoint, this.secret});

  final WebhookEndpoint endpoint;

  /// Only when a `legacy` endpoint without a secret moved to `v2`. Save it now.
  final String? secret;

  factory WebhookEndpointUpdated.fromJson(Map<String, dynamic> json) =>
      WebhookEndpointUpdated(
        endpoint: castData(json['endpoint'], WebhookEndpoint.fromJson)!,
        secret: json['secret'] as String?,
      );

  @override
  String toString() => 'WebhookEndpointUpdated(endpoint: ${endpoint.id}, '
      'secret: ${secret == null ? null : '***'})';
}

class WebhookEndpointList {
  const WebhookEndpointList({required this.items});

  /// Newest first.
  final List<WebhookEndpoint> items;

  factory WebhookEndpointList.fromJson(Map<String, dynamic> json) =>
      WebhookEndpointList(
          items: castList(json['items'], WebhookEndpoint.fromJson));
}

class WebhookEndpointDeleted {
  const WebhookEndpointDeleted({required this.id, required this.deleted});

  final String id;
  final bool deleted;

  factory WebhookEndpointDeleted.fromJson(Map<String, dynamic> json) =>
      WebhookEndpointDeleted(
          id: json['id'] as String, deleted: json['deleted'] as bool);
}

class WebhookSecretRotated {
  const WebhookSecretRotated(
      {required this.secret, required this.previousExpiresAt});

  /// The new secret. Save it now: it is never shown again.
  final String secret;

  /// When the old one stops signing; null when it already has.
  final String? previousExpiresAt;

  factory WebhookSecretRotated.fromJson(Map<String, dynamic> json) =>
      WebhookSecretRotated(
        secret: json['secret'] as String,
        previousExpiresAt: json['previousExpiresAt'] as String?,
      );

  @override
  String toString() => 'WebhookSecretRotated(secret: ***, '
      'previousExpiresAt: $previousExpiresAt)';
}

class WebhookPingSent {
  const WebhookPingSent({required this.eventId, required this.deliveryId});

  final String eventId;

  /// Read it with `webhooks.getDelivery` to see how the ping went.
  final String deliveryId;

  factory WebhookPingSent.fromJson(Map<String, dynamic> json) =>
      WebhookPingSent(
        eventId: json['eventId'] as String,
        deliveryId: json['deliveryId'] as String,
      );
}

// ---------------------------------------------------------------- catalogue

class WebhookEventTypeInfo {
  const WebhookEventTypeInfo({
    required this.type,
    required this.object,
    required this.description,
  });

  final String type;

  /// What `data.object` is in this event.
  final String object;
  final String description;

  factory WebhookEventTypeInfo.fromJson(Map<String, dynamic> json) =>
      WebhookEventTypeInfo(
        type: json['type'] as String,
        object: json['object'] as String,
        description: json['description'] as String,
      );
}

class WebhookEventCatalogue {
  const WebhookEventCatalogue({required this.apiVersions, required this.types});

  final List<String> apiVersions;
  final List<WebhookEventTypeInfo> types;

  factory WebhookEventCatalogue.fromJson(Map<String, dynamic> json) =>
      WebhookEventCatalogue(
        apiVersions: _strings(json['apiVersions']),
        types: castList(json['types'], WebhookEventTypeInfo.fromJson),
      );
}

// ---------------------------------------------------------------- deliveries

/// The delivery statuses to filter by. `failed`: we stopped trying.
/// `cancelled`: the endpoint was switched off or deleted before it could be
/// sent.
enum WebhookDeliveryStatus {
  pending('pending'),
  sending('sending'),
  succeeded('succeeded'),
  failed('failed'),
  cancelled('cancelled');

  const WebhookDeliveryStatus(this.wire);
  final String wire;
}

/// One event on its way to one endpoint, with all its attempts.
class WebhookDelivery {
  const WebhookDelivery({
    required this.id,
    required this.endpointId,
    required this.eventId,
    required this.eventType,
    required this.status,
    required this.attempts,
    required this.nextAttemptAt,
    required this.lastAttemptAt,
    required this.deadlineAt,
    required this.responseStatus,
    required this.latencyMs,
    required this.errorCode,
    required this.responseBody,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The same as the `Waysdrop-Delivery-Id` header.
  final String id;
  final String endpointId;

  /// `evt_...`: the same as `event.id` in what you receive.
  final String eventId;

  /// On a `legacy` endpoint the old name, such as `p2p.delivery.created`.
  final String eventType;

  /// `pending`, `sending`, `succeeded`, `failed` or `cancelled` (open).
  final String status;
  final int attempts;
  final String? nextAttemptAt;
  final String? lastAttemptAt;

  /// We stop trying at this time.
  final String deadlineAt;

  /// The HTTP status your address answered with.
  final int? responseStatus;
  final int? latencyMs;

  /// Why the last attempt failed: `TIMEOUT`, `CONNECTION_FAILED`,
  /// `DNS_FAILED`, `TLS_FAILED`, `URL_REFUSED`, `HTTP_STATUS` (your address
  /// answered with an error, see [responseStatus]), `REDIRECT_NOT_FOLLOWED`,
  /// `API_KEY_INACTIVE`, `NOT_A_LEGACY_EVENT`, `NOT_A_V2_EVENT`,
  /// `INTERNAL_ERROR`, `ENDPOINT_DISABLED`, `MAX_ATTEMPTS` or
  /// `DEADLINE_EXCEEDED`. New codes can be added.
  final String? errorCode;

  /// The first 1024 characters of what your address answered.
  final String? responseBody;
  final String createdAt;
  final String updatedAt;

  factory WebhookDelivery.fromJson(Map<String, dynamic> json) =>
      WebhookDelivery(
        id: json['id'] as String,
        endpointId: json['endpointId'] as String,
        eventId: json['eventId'] as String,
        eventType: json['eventType'] as String,
        status: json['status'] as String,
        attempts: (json['attempts'] as num).toInt(),
        nextAttemptAt: json['nextAttemptAt'] as String?,
        lastAttemptAt: json['lastAttemptAt'] as String?,
        deadlineAt: json['deadlineAt'] as String,
        responseStatus: (json['responseStatus'] as num?)?.toInt(),
        latencyMs: (json['latencyMs'] as num?)?.toInt(),
        errorCode: json['errorCode'] as String?,
        responseBody: json['responseBody'] as String?,
        createdAt: json['createdAt'] as String,
        updatedAt: json['updatedAt'] as String,
      );
}

class WebhookDeliveryDetail extends WebhookDelivery {
  const WebhookDeliveryDetail({
    required super.id,
    required super.endpointId,
    required super.eventId,
    required super.eventType,
    required super.status,
    required super.attempts,
    required super.nextAttemptAt,
    required super.lastAttemptAt,
    required super.deadlineAt,
    required super.responseStatus,
    required super.latencyMs,
    required super.errorCode,
    required super.responseBody,
    required super.createdAt,
    required super.updatedAt,
    required this.request,
  });

  /// `body` is the exact text we sent; null before the first attempt.
  final ({String? body}) request;

  factory WebhookDeliveryDetail.fromJson(Map<String, dynamic> json) {
    final delivery = WebhookDelivery.fromJson(json);
    return WebhookDeliveryDetail(
      id: delivery.id,
      endpointId: delivery.endpointId,
      eventId: delivery.eventId,
      eventType: delivery.eventType,
      status: delivery.status,
      attempts: delivery.attempts,
      nextAttemptAt: delivery.nextAttemptAt,
      lastAttemptAt: delivery.lastAttemptAt,
      deadlineAt: delivery.deadlineAt,
      responseStatus: delivery.responseStatus,
      latencyMs: delivery.latencyMs,
      errorCode: delivery.errorCode,
      responseBody: delivery.responseBody,
      createdAt: delivery.createdAt,
      updatedAt: delivery.updatedAt,
      request: (body: (json['request'] as Map)['body'] as String?),
    );
  }
}

class WebhookDeliveryPage {
  const WebhookDeliveryPage({required this.items, required this.page});

  /// Newest first.
  final List<WebhookDelivery> items;

  /// `nextCursor` is null on the last page.
  final StorefrontPageInfo page;

  factory WebhookDeliveryPage.fromJson(Map<String, dynamic> json) =>
      WebhookDeliveryPage(
        items: castList(json['items'], WebhookDelivery.fromJson),
        page: castData(json['page'], StorefrontPageInfo.fromJson)!,
      );
}

// ---------------------------------------------------------------- replay

/// `all` (the default): also what your address already accepted.
/// `undelivered`: what it never accepted, or was never sent. `failed`: only
/// what we tried to send and could not.
enum WebhookReplayScope {
  all('all'),
  undelivered('undelivered'),
  failed('failed');

  const WebhookReplayScope(this.wire);
  final String wire;
}

/// Events to send again. Give [from] or [fromText], and [to] or [toText]:
/// neither or both of a pair is an [ArgumentError] from `webhooks.replay`.
class ReplayWebhooks {
  const ReplayWebhooks({
    this.from,
    this.fromText,
    this.to,
    this.toText,
    this.types,
    this.scope,
  });

  /// From this time on, at most 28 days ago.
  final DateTime? from;

  /// [from] as ISO 8601 text with a zone, sent as given: for `nextFrom`.
  final String? fromText;

  /// Up to, not including, this time: at most 7 days after [from].
  final DateTime? to;

  /// [to] as ISO 8601 text with a zone, sent as given.
  final String? toText;

  /// At most 40. Left out: everything the endpoint is sent.
  final List<String>? types;
  final WebhookReplayScope? scope;

  static String _time(DateTime? time, String? text, String name) {
    if ((time == null) == (text == null)) {
      throw ArgumentError('Pass $name or ${name}Text, not both and not none.');
    }
    return text ?? time!.toUtc().toIso8601String();
  }

  Map<String, dynamic> toJson() => {
        'from': _time(from, fromText, 'from'),
        'to': _time(to, toText, 'to'),
        if (types != null) 'types': types,
        if (scope != null) 'scope': scope!.wire,
      };
}

class WebhookReplayQueued {
  const WebhookReplayQueued({required this.queued, required this.nextFrom});

  /// How many events are on their way again.
  final int queued;

  /// There is more: call again with this as `fromText`. Null when done.
  final String? nextFrom;

  factory WebhookReplayQueued.fromJson(Map<String, dynamic> json) =>
      WebhookReplayQueued(
        queued: (json['queued'] as num).toInt(),
        nextFrom: json['nextFrom'] as String?,
      );
}
