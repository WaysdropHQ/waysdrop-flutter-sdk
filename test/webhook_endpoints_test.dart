// `client.webhooks`: what each call sends, and what an error says.

import 'dart:convert';

import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

import 'support/stub_server.dart';

final apiKey = 'wsp_staging_${'a' * 64}';
const id = '0193b2f4-0000-7000-8000-00000000a001';
const endpoints = '/v2/webhooks/endpoints';
const deliveries = '/v2/webhooks/deliveries';
const secret = 'whsec_do-not-print-7f3a';

const endpoint = <String, Object?>{
  'id': id,
  'url': 'https://shop.example/hook',
  'description': null,
  'enabledEvents': ['*'],
  'apiVersion': '2026-11-25',
  'format': 'v2',
  'status': 'enabled',
  'disabledReason': null,
  'disabledAt': null,
  'livemode': false,
  'apiKeyId': null,
  'secret': {
    'prefix': 'whsec_abcd',
    'createdAt': '2026-12-20T00:00:00.000Z',
    'previousExpiresAt': null,
  },
  'failingSince': null,
  'lastSuccessAt': null,
  'createdAt': '2026-12-20T00:00:00.000Z',
  'updatedAt': '2026-12-20T00:00:00.000Z',
};

const delivery = <String, Object?>{
  'id': id,
  'endpointId': id,
  'eventId': 'evt_1',
  'eventType': 'delivery.collected',
  'status': 'succeeded',
  'attempts': 1,
  'nextAttemptAt': null,
  'lastAttemptAt': '2026-12-20T00:00:00.000Z',
  'deadlineAt': '2026-12-21T00:00:00.000Z',
  'responseStatus': 200,
  'latencyMs': 12,
  'errorCode': null,
  'responseBody': 'ok',
  'createdAt': '2026-12-20T00:00:00.000Z',
  'updatedAt': '2026-12-20T00:00:00.000Z',
};

Answer ok(Object? data, {int status = 200}) =>
    Answer(jsonEncode({'success': true, 'message': 'OK', 'data': data}),
        status: status);

/// An error body as `/v2/*` sends it: the wrong fields are beside `details`.
Answer problem(int status, String code,
        {Map<String, Object?> details = const {},
        Map<String, Object?> extra = const {}}) =>
    Answer(
        jsonEncode({
          'type': 'about:blank',
          'title': 'Title',
          'status': status,
          'detail': 'Words about $code.',
          'code': code,
          'statusCode': status,
          'message': 'Words about $code.',
          'correlationId': 'call-1',
          'details': {'code': code, ...details},
          ...extra,
        }),
        status: status);

Future<WaysdropException> failure(Future<Object?> call) async {
  try {
    await call;
  } on WaysdropException catch (e) {
    return e;
  }
  throw StateError('the call did not fail');
}

void main() {
  late Stub stub;
  late WaysdropClient client;
  late WebhooksApi webhooks;

  setUp(() async {
    stub = await Stub.start();
    // The display currency belongs to other calls: it must not show up here.
    client = WaysdropClient(
        apiKey: apiKey, baseUrl: stub.url, displayCurrency: 'NGN');
    webhooks = client.webhooks;
  });

  tearDown(() async {
    client.close();
    await stub.close();
  });

  const create = CreateWebhookEndpoint(
      url: 'https://shop.example/hook', enabledEvents: ['*']);

  test('each call sends its method, path and body, and gives back `data`',
      () async {
    final page = {
      'items': [delivery],
      'page': {'limit': 20, 'nextCursor': null},
    };
    // call, method, path, body (null: none), answered data, a read of it.
    final calls = <(
      Future<Object?> Function(),
      String,
      String,
      Object?,
      Object?,
    )>[
      (
        () async => (await webhooks.listEventTypes()).types.single.type,
        'GET',
        '/v2/webhooks/event-types',
        null,
        {
          'apiVersions': ['2026-11-25'],
          'types': [
            {'type': 'ping', 'object': 'ping', 'description': 'A test'}
          ],
        },
      ),
      (
        () async => (await webhooks.createEndpoint(create)).secret,
        'POST',
        endpoints,
        {
          'url': 'https://shop.example/hook',
          'enabledEvents': ['*']
        },
        {'endpoint': endpoint, 'secret': secret},
      ),
      (
        () async => (await webhooks.listEndpoints()).items.single.id,
        'GET',
        endpoints,
        null,
        {
          'items': [endpoint]
        },
      ),
      (
        () async => (await webhooks.getEndpoint(id)).secret!.prefix,
        'GET',
        '$endpoints/$id',
        null,
        endpoint,
      ),
      (
        () async => (await webhooks.updateEndpoint(
                id,
                const UpdateWebhookEndpoint(
                    status: WebhookEndpointStatus.disabled)))
            .endpoint
            .status,
        'PATCH',
        '$endpoints/$id',
        {'status': 'disabled'},
        {'endpoint': endpoint},
      ),
      (
        () async => (await webhooks.deleteEndpoint(id)).deleted,
        'DELETE',
        '$endpoints/$id',
        null,
        {'id': id, 'deleted': true},
      ),
      (
        () async => (await webhooks.rotateSecret(id)).secret,
        'POST',
        '$endpoints/$id/secret/rotate',
        <String, Object?>{},
        {'secret': secret, 'previousExpiresAt': null},
      ),
      (
        () async =>
            (await webhooks.rotateSecret(id, expiresInSeconds: 0)).secret,
        'POST',
        '$endpoints/$id/secret/rotate',
        {'expiresInSeconds': 0},
        {'secret': secret, 'previousExpiresAt': null},
      ),
      (
        () async => (await webhooks.ping(id)).deliveryId,
        'POST',
        '$endpoints/$id/ping',
        null,
        {'eventId': 'evt_1', 'deliveryId': id},
      ),
      (
        () async => (await webhooks.listDeliveries(id)).items.single.attempts,
        'GET',
        '$endpoints/$id/deliveries',
        null,
        page,
      ),
      (
        () async => (await webhooks.replay(
                id, const ReplayWebhooks(fromText: 'a', toText: 'b')))
            .queued,
        'POST',
        '$endpoints/$id/replay',
        {'from': 'a', 'to': 'b'},
        {'queued': 3, 'nextFrom': null},
      ),
      (
        () async => (await webhooks.getDelivery(id)).request.body,
        'GET',
        '$deliveries/$id',
        null,
        {
          ...delivery,
          'request': {'body': '{}'}
        },
      ),
      (
        () async => (await webhooks.resendDelivery(id)).latencyMs,
        'POST',
        '$deliveries/$id/resend',
        null,
        delivery,
      ),
    ];
    final answers = <Object?>[];
    for (final (call, method, path, body, data) in calls) {
      stub.handle = (_) => ok(data);
      answers.add(await call());
      final sent = stub.seen.last;
      expect('${sent.method} ${sent.path}', '$method $path');
      expect(sent.uri.hasQuery, isFalse, reason: path);
      if (body == null) {
        expect(sent.bytes, isEmpty, reason: '$method $path');
      } else {
        expect(sent.json, body, reason: '$method $path');
      }
      expect(sent.headers['api-key'], apiKey);
      expect(sent.headers.containsKey('idempotency-key'), isFalse);
    }
    expect(stub.seen, hasLength(calls.length));
    expect(answers, [
      'ping',
      secret,
      id,
      'whsec_abcd',
      'enabled',
      true,
      secret,
      secret,
      id,
      1,
      3,
      '{}',
      12,
    ]);
  });

  test('a removed description is sent as null, a left out one is not',
      () async {
    stub.handle = (_) => ok({'endpoint': endpoint});
    await webhooks.updateEndpoint(
        id, const UpdateWebhookEndpoint(removeDescription: true));
    await webhooks.updateEndpoint(id,
        const UpdateWebhookEndpoint(description: 'x', removeDescription: true));
    await webhooks.updateEndpoint(id, const UpdateWebhookEndpoint());
    expect([
      for (final r in stub.seen) r.json
    ], [
      {'description': null},
      {'description': null},
      <String, Object?>{},
    ]);
  });

  test('listDeliveries sends only the filters it was given', () async {
    stub.handle = (_) => ok({
          'items': <Object?>[],
          'page': {'limit': 50, 'nextCursor': 'n'},
        });
    await webhooks.listDeliveries(id,
        limit: 50,
        cursor: 'a+/=',
        status: WebhookDeliveryStatus.failed,
        eventType: 'delivery.collected');
    final page =
        await webhooks.listDeliveries(id, status: WebhookDeliveryStatus.failed);
    expect(page.page.nextCursor, 'n');
    expect([
      for (final r in stub.seen) r.uri.queryParameters
    ], [
      {
        'limit': '50',
        'cursor': 'a+/=',
        'status': 'failed',
        'eventType': 'delivery.collected',
      },
      {'status': 'failed'},
    ]);
  });

  test('replay takes dates, and `nextFrom` goes back as it came', () async {
    const nextFrom = '2026-12-20T10:00:00.123Z';
    stub.handle = (_) =>
        ok({'queued': 500, 'nextFrom': stub.seen.length > 1 ? null : nextFrom});
    final to = DateTime.utc(2026, 12, 21);
    ReplayWebhooks body({DateTime? from, String? fromText}) => ReplayWebhooks(
        from: from,
        fromText: fromText,
        to: to,
        types: const ['order.created'],
        scope: WebhookReplayScope.undelivered);
    var queued = await webhooks.replay(
        id, body(from: DateTime.parse('2026-12-20T01:00:00+01:00')));
    while (queued.nextFrom != null) {
      queued = await webhooks.replay(id, body(fromText: queued.nextFrom));
    }
    const rest = {
      'to': '2026-12-21T00:00:00.000Z',
      'types': ['order.created'],
      'scope': 'undelivered',
    };
    expect([
      for (final r in stub.seen) r.json
    ], [
      {'from': '2026-12-20T00:00:00.000Z', ...rest},
      {'from': nextFrom, ...rest},
    ]);
  });

  test('replay with neither or both of a pair sends nothing', () async {
    final at = DateTime.utc(2026);
    for (final body in [
      ReplayWebhooks(to: at),
      ReplayWebhooks(from: at),
      ReplayWebhooks(from: at, fromText: 'a', to: at),
      ReplayWebhooks(from: at, to: at, toText: 'b'),
    ]) {
      await expectLater(webhooks.replay(id, body), throwsArgumentError);
    }
    expect(stub.seen, isEmpty);
  });

  test('every documented code comes through with its status', () async {
    expect(webhookErrorStatus, hasLength(20));
    for (final MapEntry(key: code, value: status)
        in webhookErrorStatus.entries) {
      stub.handle = (_) => problem(status, code);
      final e = await failure(webhooks.getEndpoint(id));
      expect(e.code, code);
      expect(e.statusCode, status, reason: code);
      expect(e.message, 'Words about $code.');
      expect(e.correlationId, 'call-1');
    }
  });

  test('a wrong field, a refused key and a used up quota are all readable',
      () async {
    const errors = [
      {'field': 'url', 'message': 'url should not be empty'}
    ];
    const quota = {
      'limit': 100,
      'remaining': 0,
      'resetAt': '2026-12-30T00:00:00.000Z',
      'resetIn': 60,
    };
    Future<WaysdropException> refused(Answer answer) {
      stub.handle = (_) => answer;
      return failure(webhooks.createEndpoint(create));
    }

    final wrong = await refused(
        problem(400, 'VALIDATION_FAILED', extra: {'errors': errors}));
    expect([for (final e in wrong.errors) '${e.field}: ${e.message}'],
        ['url: url should not be empty']);
    expect(wrong.code, 'VALIDATION_FAILED');

    // `details.errors` is read first.
    final both = await refused(problem(400, 'VALIDATION_FAILED', details: {
      'errors': [
        {'field': 'a', 'message': 'b'}
      ]
    }, extra: {
      'errors': errors
    }));
    expect(both.errors.single.field, 'a');

    final key = await refused(problem(403, 'FORBIDDEN', details: {
      'reason': 'API_KEY_STORE_SUSPENDED',
      'nextStep': 'Contact support.',
    }));
    expect(key.reason, 'API_KEY_STORE_SUSPENDED');
    expect(key.nextStep, 'Contact support.');
    expect(key.errors, isEmpty);
    expect(key.quota, isNull);

    final limit = await refused(problem(429, 'RATE_LIMITED',
        details: {'reason': 'QUOTA_EXCEEDED', 'quota': quota}));
    expect(limit.quota, quota);
  });

  test('an unknown status, format and errorCode do not fail', () async {
    stub.handle = (_) => ok({...endpoint, 'format': 'v9', 'status': 'paused'});
    final read = await webhooks.getEndpoint(id);
    expect([read.format, read.status], ['v9', 'paused']);
    stub.handle = (_) => ok({
          ...delivery,
          'status': 'queued',
          'errorCode': 'SOMETHING_NEW',
          'request': {'body': null},
        });
    final sent = await webhooks.getDelivery(id);
    expect([sent.status, sent.errorCode], ['queued', 'SOMETHING_NEW']);
    expect(sent.request.body, isNull);
  });

  test('an empty id, "." and ".." send nothing', () async {
    for (final bad in ['', '.', '..']) {
      for (final call in <Future<Object?> Function()>[
        () => webhooks.getEndpoint(bad),
        () => webhooks.updateEndpoint(bad, const UpdateWebhookEndpoint()),
        () => webhooks.deleteEndpoint(bad),
        () => webhooks.rotateSecret(bad),
        () => webhooks.ping(bad),
        () => webhooks.listDeliveries(bad),
        () => webhooks.replay(
            bad, const ReplayWebhooks(fromText: 'a', toText: 'b')),
        () => webhooks.getDelivery(bad),
        () => webhooks.resendDelivery(bad),
      ]) {
        await expectLater(call(), throwsArgumentError);
      }
    }
    expect(stub.seen, isEmpty);
  });

  test('printing an answer never shows the secret', () async {
    stub.handle = (_) => ok({
          'endpoint': endpoint,
          'secret': secret,
          'previousExpiresAt': null,
        });
    final answers = <Object>[
      await webhooks.createEndpoint(create),
      await webhooks.updateEndpoint(id, const UpdateWebhookEndpoint()),
      await webhooks.rotateSecret(id),
    ];
    for (final answer in answers) {
      expect('$answer', contains('***'));
      expect('$answer', isNot(contains(secret)));
    }
  });
}
