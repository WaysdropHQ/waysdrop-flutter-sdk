import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

const t0 = 1764064800;
const body = '{"id":"evt_1","type":"ping"}';
const s1 = 'whsec_test_secret_1';
const s2 = 'whsec_test_secret_2';
const sig1 = '2d8c9de56f2119e98f2d7a387ed72076c1ac7cc613657e59acbcd83540bc523f';

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync())
        as Map<String, dynamic>;

int Function() at(int sec) => () => sec;

String hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Independent signer (the server's algorithm), for generated cases.
String sign(List<String> secrets, String t, List<int> data) => [
      't=$t',
      for (final s in secrets)
        'v1=${hex(Hmac(sha256, utf8.encode(s)).convert([
              ...utf8.encode('$t.'),
              ...data
            ]).bytes)}',
    ].join(',');

/// Runs [fn] and returns the reason it threw, or "OK".
String outcome(void Function() fn) {
  try {
    fn();
    return 'OK';
  } on WebhookSignatureError catch (e) {
    return e.reason.code;
  }
}

String verify(List<int> data, String? header, Object? secrets,
        {int tolerance = 300, int Function()? now}) =>
    outcome(() => verifyWebhookV2(data, header, secrets,
        toleranceSeconds: tolerance, now: now));

List<String> strings(Object? v) => (v as List).cast<String>();

void main() {
  test("reasons match the spec's six codes", () {
    final spec = fixture('webhook-v2-signature.json');
    expect(
        WebhookSignatureErrorReason.values.map((r) => r.code).toList()..sort(),
        strings(spec['errorCodes'])..sort());
    expect(webhookV2DefaultToleranceSeconds, spec['defaultToleranceSec']);
  });

  group('spec signing vectors verify and our signer reproduces them', () {
    final spec = fixture('webhook-v2-signature.json');
    for (final v in (spec['signing'] as List).cast<Map<String, dynamic>>()) {
      test(v['name'] as String, () {
        final data = utf8.encode(v['rawBody'] as String);
        final secrets = strings(v['secrets']);
        expect(
            verify(data, v['header'] as String, secrets,
                now: at(v['timestamp'] as int)),
            'OK');
        expect(sign(secrets, '${v['timestamp']}', data), v['header']);
      });
    }
  });

  group('spec verification vectors', () {
    final spec = fixture('webhook-v2-signature.json');
    for (final v
        in (spec['verification'] as List).cast<Map<String, dynamic>>()) {
      test('${v['name']} -> ${v['expected']}', () {
        final got = outcome(() => constructWebhookEventV2(
              utf8.encode(v['rawBody'] as String),
              v['header'] as String,
              strings(v['secrets']),
              toleranceSeconds: v['toleranceSec'] as int,
              now: at(v['now'] as int),
            ));
        expect(got, v['expected']);
      });
    }
  });

  group('server-signer vectors', () {
    final file = fixture('webhook-v2-server-vectors.json');
    for (final v in (file['vectors'] as List).cast<Map<String, dynamic>>()) {
      test(v['name'] as String, () {
        final hexBody = v['rawBodyHex'] as String;
        final bytes = <int>[
          for (var i = 0; i + 1 < hexBody.length; i += 2)
            int.parse(hexBody.substring(i, i + 2), radix: 16),
        ];
        expect(utf8.decode(bytes), v['rawBody']);
        final secrets = strings(v['secrets']);
        final now = at(v['timestamp'] as int);
        final header = v['header'] as String;
        // List<int>, and a Uint8List view at an offset.
        final padded = Uint8List(bytes.length + 7)
          ..setRange(3, 3 + bytes.length, bytes);
        for (final data in [
          bytes,
          Uint8List.sublistView(padded, 3, 3 + bytes.length)
        ]) {
          expect(verify(data, header, secrets, now: now), 'OK');
        }
        for (final s in secrets) {
          expect(verify(bytes, header, s, now: now), 'OK');
        }
      });
    }
  });

  test('tampered body and wrong secret are SIGNATURE_MISMATCH', () {
    final header = 't=$t0,v1=$sig1';
    expect(verify(utf8.encode('$body '), header, s1, now: at(t0)),
        'SIGNATURE_MISMATCH');
    final flipped = utf8.encode(body)..[5] ^= 1;
    expect(verify(flipped, header, s1, now: at(t0)), 'SIGNATURE_MISMATCH');
    expect(verify(utf8.encode(body), header, ['whsec_wrong'], now: at(t0)),
        'SIGNATURE_MISMATCH');
  });

  test('old and future timestamps are refused; the boundary is inclusive', () {
    final header = 't=$t0,v1=$sig1';
    final data = utf8.encode(body);
    expect(verify(data, header, s1, now: at(t0 + 300)), 'OK');
    expect(verify(data, header, s1, now: at(t0 - 300)), 'OK');
    expect(verify(data, header, s1, now: at(t0 + 301)),
        'TIMESTAMP_OUT_OF_TOLERANCE');
    expect(verify(data, header, s1, now: at(t0 - 301)),
        'TIMESTAMP_OUT_OF_TOLERANCE');
    expect(verify(data, header, s1, tolerance: 10, now: at(t0 + 11)),
        'TIMESTAMP_OUT_OF_TOLERANCE');
    // Default clock: a header from 2025 is long expired; a fresh one verifies.
    expect(verify(data, header, s1), 'TIMESTAMP_OUT_OF_TOLERANCE');
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    expect(verify(data, sign([s1], '$nowSec', data), s1), 'OK');
    // Milliseconds from a caller fail closed.
    expect(verify(data, header, s1, now: at(t0 * 1000)),
        'TIMESTAMP_OUT_OF_TOLERANCE');
  });

  test('the MAC covers t as sent: leading zeros are not the same t', () {
    final data = utf8.encode(body);
    expect(
        verify(data, 't=0$t0,v1=$sig1', s1, now: at(t0)), 'SIGNATURE_MISMATCH');
    expect(verify(data, sign([s1], '0$t0', data), s1, now: at(t0)), 'OK');
  });

  test('rotation: header with two v1, either secret alone, or both', () {
    final data = utf8.encode(body);
    final header = sign([s1, s2], '$t0', data);
    for (final secrets in <Object>[
      [s1],
      [s2],
      [s1, s2],
      [s2, s1],
      ['whsec_x', s2],
      s1,
    ]) {
      expect(verify(data, header, secrets, now: at(t0)), 'OK',
          reason: '$secrets');
    }
    expect(verify(data, sign([s1], '$t0', data), [s2, s1], now: at(t0)), 'OK');
    expect(verify(data, header, ['whsec_x', 'whsec_y'], now: at(t0)),
        'SIGNATURE_MISMATCH');
  });

  test('malformed headers are MALFORMED_HEADER', () {
    final cases = <String>[
      'garbage',
      't=',
      'v1=$sig1',
      't=$t0',
      't=$t0,',
      ',t=$t0,v1=$sig1',
      't=$t0,=x,v1=$sig1',
      't=$t0,v1',
      't=-1,v1=$sig1',
      't=1.5,v1=$sig1',
      't=0x10,v1=$sig1',
      't=1234567890123,v1=$sig1',
      't=$t0,t=$t0,v1=$sig1',
      't= $t0,v1=$sig1',
      't=$t0, v1=$sig1',
      't=$t0,v1=${sig1.substring(1)}',
      't=$t0,v1=${sig1}0',
      't=$t0,v1=${sig1.toUpperCase()}',
      't=$t0,v1=${'z' * 64}',
      't=$t0,v1=$sig1,${'x' * 1024}',
      // Whole-string matching: a trailing newline is not a digit or a hex digit.
      't=$t0\n,v1=$sig1',
      't=$t0,v1=$sig1\n',
      // ASCII only: Arabic-Indic digits, and any non-ASCII character.
      't=\u0661\u0662,v1=$sig1',
      't=$t0,v1=$sig1,x=\u00e9',
      // Over 1024 bytes while under 1024 characters.
      't=$t0,v1=$sig1,x=${'\u00e9' * 600}',
    ];
    for (final h in cases) {
      expect(verify(utf8.encode(body), h, s1, now: at(t0)), 'MALFORMED_HEADER',
          reason: h);
    }
  });

  test(
      'parsing: unknown schemes and bad v1 are skipped; at most 8 v1 are compared',
      () {
    final data = utf8.encode(body);
    final zeros = '0' * 64;
    expect(verify(data, 'v2=ab,t=$t0,x=y,v1=$zeros,v1=$sig1', s1, now: at(t0)),
        'OK');
    String build(int decoys) => [
          't=$t0',
          for (var i = 0; i < decoys; i++) 'v1=$zeros',
          'v1=$sig1'
        ].join(',');
    expect(verify(data, build(8), s1, now: at(t0)), 'SIGNATURE_MISMATCH');
    expect(verify(data, build(7), s1, now: at(t0)), 'OK');
  });

  test('check order: header, then secrets, then format, then time, then MAC',
      () {
    final data = utf8.encode(body);
    expect(verify(data, null, const <String>[], now: at(t0)), 'MISSING_HEADER');
    expect(verify(data, '', s1, now: at(t0)), 'MISSING_HEADER');
    expect(
        verify(data, 'garbage', const <String>[], now: at(t0)), 'NO_SECRETS');
    for (final none in <Object?>[
      null,
      '',
      [''],
      <String?>[],
      <String?>[null, '']
    ]) {
      expect(verify(data, 't=$t0,v1=$sig1', none, now: at(t0)), 'NO_SECRETS',
          reason: '$none');
    }
    expect(verify(data, 't=1,v1=${'0' * 64}', s1, now: at(t0)),
        'TIMESTAMP_OUT_OF_TOLERANCE');
  });

  test('bad options throw ArgumentError, not a pass', () {
    final data = utf8.encode(body);
    expect(
        () => verifyWebhookV2(data, 't=$t0,v1=$sig1', s1,
            toleranceSeconds: -1, now: at(t0)),
        throwsArgumentError);
    expect(() => verifyWebhookV2(data, 't=$t0,v1=$sig1', 42, now: at(t0)),
        throwsArgumentError);
  });

  test('errors never carry the secret, the signature or the body', () {
    const secret = 'whsec_do_not_leak_me';
    const text = 'secret body text';
    final header = 't=$t0,v1=$sig1';
    try {
      verifyWebhookV2(utf8.encode(text), header, secret, now: at(t0));
      fail('should throw');
    } on WebhookSignatureError catch (e) {
      final shown = '$e ${e.reason.message}';
      for (final leak in [secret, sig1, text, header]) {
        expect(shown.contains(leak), isFalse, reason: leak);
      }
      expect(e.reason, WebhookSignatureErrorReason.signatureMismatch);
    }
  });

  test('constructWebhookEventV2 returns the parsed event', () {
    final spec = fixture('webhook-v2-signature.json');
    final ping = (spec['signing'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((v) => v['name'] == 'ping-fixture-body');
    final event = constructWebhookEventV2(
      utf8.encode(ping['rawBody'] as String),
      ping['header'] as String,
      strings(ping['secrets']),
      now: at(ping['timestamp'] as int),
    );
    expect(event.type, 'ping');
    expect(event.sequence, 24);
    expect(event.data!['object']['object'], 'ping');
  });

  test(
      'constructWebhookEventV2: signed but not JSON or not UTF-8 is INVALID_JSON',
      () {
    final bodies = <List<int>>[
      utf8.encode('not json'),
      <int>[],
      utf8.encode('{'),
      utf8.encode('{"id":"e"} x'),
      utf8.encode('\u{feff}{}'),
      [...utf8.encode('{"id":"'), 0xff, ...utf8.encode('"}')], // invalid UTF-8
      utf8.encode('{"sequence":NaN}'),
      utf8.encode('{"sequence":Infinity}'),
    ];
    for (final b in bodies) {
      final header = sign([s1], '$t0', b);
      expect(outcome(() => constructWebhookEventV2(b, header, s1, now: at(t0))),
          'INVALID_JSON',
          reason: '$b');
    }
  });

  test('constructWebhookEventV2 verifies before parsing', () {
    expect(
        outcome(() => constructWebhookEventV2(
            utf8.encode('not json'), 't=$t0,v1=$sig1', s1,
            now: at(t0))),
        'SIGNATURE_MISMATCH');
  });

  test(
      'property: random bodies, secrets and times round-trip; any change fails',
      () {
    final rnd = Random(0x5eed); // seeded: a failure is reproducible
    List<int> bytes(int n) => List<int>.generate(n, (_) => rnd.nextInt(256));
    for (var i = 0; i < 300; i++) {
      final data = bytes(rnd.nextInt(512));
      final secrets = List.generate(
          1 + rnd.nextInt(3), (_) => 'whsec_${base64Url.encode(bytes(32))}');
      final t = rnd.nextInt(1 << 31);
      final header = sign(secrets, '$t', data);
      final skew = rnd.nextInt(601) - 300;
      expect(
          verify(data, header, secrets[rnd.nextInt(secrets.length)],
              now: at(t + skew)),
          'OK',
          reason: 'case $i');
      if (data.isNotEmpty) {
        final tampered = [...data];
        tampered[rnd.nextInt(tampered.length)] ^= 1 << rnd.nextInt(8);
        expect(
            verify(tampered, header, secrets, now: at(t)), 'SIGNATURE_MISMATCH',
            reason: 'case $i');
      }
      expect(verify([...data, rnd.nextInt(256)], header, secrets, now: at(t)),
          'SIGNATURE_MISMATCH');
      expect(verify(data, header, '${secrets[0]}x', now: at(t)),
          'SIGNATURE_MISMATCH');
      expect(
          verify(data, header.replaceFirst('t=$t', 't=${t + 1}'), secrets,
              now: at(t)),
          'SIGNATURE_MISMATCH');
    }
  });

  test('the legacy verifySignature is unchanged', () {
    final key = 'wsp_staging_${'a' * 64}';
    final sig =
        hex(Hmac(sha256, utf8.encode(key)).convert(utf8.encode(body)).bytes);
    expect(verifySignature(Uint8List.fromList(utf8.encode(body)), sig, key),
        isTrue);
    expect(
        verifySignature(
            Uint8List.fromList(utf8.encode(body)), 't=$t0,v1=$sig', key),
        isFalse);
  });

  test('delivery method comes through, known, null or unknown', () {
    for (final method in [DeliveryMethod.store, null, 'drone']) {
      final data = utf8.encode(jsonEncode({
        'id': 'evt_m',
        'type': 'delivery.collected',
        'data': {
          'object': {'object': 'delivery', 'id': 'd1', 'method': method},
        },
      }));
      final event = constructWebhookEventV2(data, sign([s1], '$t0', data), s1,
          now: at(t0));
      expect((event.data!['object'] as Map)['method'], method);
    }
  });
}
