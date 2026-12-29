// `client.webhooks`: set up where Waysdrop sends events (`/v2/webhooks`).
// Secret key only, from your server. No call adds the client's display currency
// or an idempotency key, and nothing is sent again by itself.

import 'client.dart' show StorefrontTransport;
import 'json.dart';
import 'safety.dart';
import 'webhook_endpoint_types.dart';

const _endpoints = '/v2/webhooks/endpoints';

String _endpointPath(String id, [String rest = '']) =>
    '$_endpoints/${pathSegment(id)}$rest';

String _deliveryPath(String id, [String rest = '']) =>
    '/v2/webhooks/deliveries/${pathSegment(id)}$rest';

/// `client.webhooks`: set up where Waysdrop sends events. Secret key only, so
/// from your own server, never inside an app. None of it is billed.
///
/// The API allows 180 calls a minute per IP address; create, rotate and replay
/// 10; update and resend 30; ping 5 a minute per endpoint; and 16 endpoints.
class WebhooksApi {
  WebhooksApi(this._send);

  final StorefrontTransport _send;

  Future<T> _call<T>(
    String method,
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    Object? body,
    Map<String, dynamic>? query,
  }) async =>
      castData(await _send(method, path, body: body, query: query), fromJson)!;

  /// Every event type an endpoint can be sent, with what it means.
  Future<WebhookEventCatalogue> listEventTypes() =>
      _call('GET', '/v2/webhooks/event-types', WebhookEventCatalogue.fromJson);

  /// Adds an address. Save `secret` at once: it is shown only here. Not safe to
  /// repeat: a second call makes a second endpoint, so after a lost answer look
  /// in [listEndpoints] first. At most 16 per account.
  Future<WebhookEndpointCreated> createEndpoint(CreateWebhookEndpoint body) =>
      _call('POST', _endpoints, WebhookEndpointCreated.fromJson,
          body: body.toJson());

  /// All your endpoints, newest first. There are no pages.
  Future<WebhookEndpointList> listEndpoints() =>
      _call('GET', _endpoints, WebhookEndpointList.fromJson);

  Future<WebhookEndpoint> getEndpoint(String endpointId) async =>
      _call('GET', _endpointPath(endpointId), WebhookEndpoint.fromJson);

  /// Changes the fields you send. `removeDescription: true` removes the note.
  Future<WebhookEndpointUpdated> updateEndpoint(
          String endpointId, UpdateWebhookEndpoint body) async =>
      _call('PATCH', _endpointPath(endpointId), WebhookEndpointUpdated.fromJson,
          body: body.toJson());

  /// Deletes it for good. A second time is a 404 `WEBHOOK_ENDPOINT_NOT_FOUND`.
  Future<WebhookEndpointDeleted> deleteEndpoint(String endpointId) async =>
      _call(
          'DELETE', _endpointPath(endpointId), WebhookEndpointDeleted.fromJson);

  /// Makes a new signing secret, shown only here. The old one goes on signing
  /// for a day, or [expiresInSeconds] (0 to 604800; 0 stops it at once): check
  /// with both until then.
  Future<WebhookSecretRotated> rotateSecret(String endpointId,
          {int? expiresInSeconds}) async =>
      _call('POST', _endpointPath(endpointId, '/secret/rotate'),
          WebhookSecretRotated.fromJson,
          body: <String, dynamic>{
            if (expiresInSeconds != null) 'expiresInSeconds': expiresInSeconds,
          });

  /// Sends a test event of type `ping`. At most 5 a minute per endpoint.
  Future<WebhookPingSent> ping(String endpointId) async => _call(
      'POST', _endpointPath(endpointId, '/ping'), WebhookPingSent.fromJson);

  /// What was sent to an endpoint, or is waiting. [limit] is 1 to 50 (default
  /// 20); pass `page.nextCursor` of the page before as [cursor].
  Future<WebhookDeliveryPage> listDeliveries(
    String endpointId, {
    int? limit,
    String? cursor,
    WebhookDeliveryStatus? status,
    String? eventType,
  }) async =>
      _call('GET', _endpointPath(endpointId, '/deliveries'),
          WebhookDeliveryPage.fromJson,
          query: {
            if (limit != null) 'limit': '$limit',
            if (cursor != null) 'cursor': cursor,
            if (status != null) 'status': status.wire,
            if (eventType != null) 'eventType': eventType,
          });

  /// Sends past events again, for example after your server was down. At most
  /// 7 days a call, from at most 28 days ago, and at most 500 events: while
  /// `nextFrom` is not null, call again with it as `fromText`. Your address can
  /// get an event it already has: skip those by `event.id`.
  Future<WebhookReplayQueued> replay(
          String endpointId, ReplayWebhooks body) async =>
      _call('POST', _endpointPath(endpointId, '/replay'),
          WebhookReplayQueued.fromJson,
          body: body.toJson());

  /// One delivery, with the exact body we sent. Accepted ones are kept 28 days.
  Future<WebhookDeliveryDetail> getDelivery(String deliveryId) async =>
      _call('GET', _deliveryPath(deliveryId), WebhookDeliveryDetail.fromJson);

  /// Sends one delivery again now, whatever became of it before.
  Future<WebhookDelivery> resendDelivery(String deliveryId) async => _call(
      'POST', _deliveryPath(deliveryId, '/resend'), WebhookDelivery.fromJson);
}
