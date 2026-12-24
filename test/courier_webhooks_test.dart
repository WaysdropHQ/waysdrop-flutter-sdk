@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:waysdrop/courier.dart';

import 'support/contract_document.dart';

const secret = 'whsec_test_secret_1';
const now = 1764064800;
const fixtures = 'contract/courier/fixtures/webhooks/v2';
const schemas = 'contract/courier/schemas/webhooks/v2';

String sign(List<int> body, [String with_ = secret, int t = now]) =>
    't=$t,v1=${Hmac(sha256, utf8.encode(with_)).convert([
          ...utf8.encode('$t.'),
          ...body
        ])}';

CourierEvent event(String text, {Object? secrets = secret, int at = now}) {
  final bytes = utf8.encode(text);
  return constructCourierEvent(bytes, sign(bytes), secrets, now: () => at);
}

Matcher failsBecause(String reason) => throwsA(isA<WebhookSignatureError>()
    .having((e) => e.reason.code, 'reason', reason));

/// The id and one field, read from the typed data of each event.
String summary(CourierEvent event) => switch (event) {
      JobRequestedEvent(:final data) => '${data.id} ${data.status}',
      JobRequestClosedEvent(:final data) => '${data.id} ${data.closeReason}',
      JobAssignedEvent(:final data) => '${data.id} ${data.riderId}',
      JobUnassignedEvent(:final data) => '${data.id} ${data.reason}',
      JobChangedEvent(:final data) => '${data.id} ${data.changes.first}',
      JobCancelledEvent(:final data) => '${data.id} ${data.status}',
      JobCompletedEvent(:final data) => '${data.id} ${data.status}',
      RiderUpdatedEvent(:final data) => '${data.status}',
      VehicleUpdatedEvent(:final data) => '${data.id} ${data.approval}',
      PingEvent(:final data) => '${data.id} ${data.message}',
      UnknownCourierEvent() => 'unknown',
    };

void main() {
  final vectors = readJsonFile('$fixtures/signature.json');

  test('every verification case of the contract', () {
    final cases = vectors['verification'] as List<dynamic>;
    expect(cases.length, greaterThan(20));
    for (final c in cases.cast<Map<String, dynamic>>()) {
      CourierEvent run() => constructCourierEvent(
            utf8.encode(c['rawBody'] as String),
            c['header'] as String?,
            (c['secrets'] as List<dynamic>).cast<String>(),
            toleranceSeconds: c['toleranceSec'] as int,
            now: () => c['now'] as int,
          );
      final expected = c['expected'] as String;
      if (expected == 'OK') {
        // The signed body is a bare `ping`, not a whole event: once the
        // signature passes, reading it as a PingEvent fails.
        expect(run, throwsFormatException, reason: '${c['name']}');
      } else {
        expect(run, failsBecause(expected), reason: '${c['name']}');
      }
    }
  });

  group('the ten fixtures', () {
    for (final type in courierEventTypes) {
      test(type, () {
        final text = File('$fixtures/$type.json').readAsStringSync();
        final body = jsonDecode(text) as Map<String, dynamic>;
        final schema = readJsonFile('$schemas/$type.v1.json');
        expect(problems(body, schema, root: schema), isEmpty);

        final read = event(text);
        expect(read, isNot(isA<UnknownCourierEvent>()));
        expect(read.type, type);
        expect(read.id, body['id']);
        expect(read.livemode, body['livemode']);
        expect(read.sequence, body['sequence']);
        expect(read.accountId, (body['account'] as Map)['id']);
        expect(read.objectId, ((body['data'] as Map)['object'] as Map)['id']);
        expect(read.toJson(), body);
        expect(summary(read), isNot('unknown'));
      });
    }
  });

  test("the contract's ping is a PingEvent", () {
    final ping = event(File('$fixtures/ping.json').readAsStringSync());
    expect(ping, isA<PingEvent>());
    expect(ping.type, 'ping');
    expect(ping.livemode, isTrue);
    expect((ping as PingEvent).data.message, isNotEmpty);
  });

  test('a type this version does not know still comes through', () {
    // Even a body with almost nothing in it.
    final bare = event('{"type":"job.something_new"}');
    expect(bare, isA<UnknownCourierEvent>());
    expect(bare.type, 'job.something_new');
    expect(bare.objectId, '');
    expect(bare.sequence, isNull);
  });

  test('one changed byte, two secrets and the edge of the five minutes', () {
    final body = utf8.encode('{"id":"evt_1","type":"job.something_new"}');
    final header = sign(body);
    final changed = [...body]..[10] ^= 1;
    expect(() => constructCourierEvent(changed, header, secret, now: () => now),
        failsBecause('SIGNATURE_MISMATCH'));
    constructCourierEvent(body, header, ['whsec_new', null, secret],
        now: () => now);
    constructCourierEvent(body, header, secret, now: () => now + 300);
    expect(
        () => constructCourierEvent(body, header, secret, now: () => now + 301),
        failsBecause('TIMESTAMP_OUT_OF_TOLERANCE'));
  });

  test('parsed JSON instead of the raw bytes says how to fix it', () {
    for (final parsed in <Object>[
      {'type': 'ping'},
      [
        {'type': 'ping'}
      ],
    ]) {
      expect(
          () => constructCourierEvent(parsed, 't=1,v1=00', secret),
          throwsA(isA<ArgumentError>().having(
              (e) => '${e.message}', 'message', contains('raw bytes'))));
    }
  });
}
