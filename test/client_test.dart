import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:waysdrop/src/errors.dart';
import 'package:waysdrop/src/webhooks.dart';

void main() {
  late Map<String, dynamic> fixture;

  setUp(() {
    final path = '../waysdrop-api-spec/fixtures/signature.json';
    fixture = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  });

  test('validateApiKey rejects bad keys', () {
    expect(() => validateApiKey('bad'), throwsArgumentError);
    expect(() => validateApiKey(fixture['apiKey'] as String), returnsNormally);
  });

  test('inferBaseUrl', () {
    expect(inferBaseUrl(fixture['apiKey'] as String), 'https://staging-api.waysdrop.com');
  });

  test('verifySignature', () {
    final raw = Uint8List.fromList(utf8.encode(fixture['rawBody'] as String));
    expect(
      verifySignature(raw, fixture['signature'] as String, fixture['apiKey'] as String),
      isTrue,
    );
    expect(
      verifySignature(raw, 'bad', fixture['apiKey'] as String),
      isFalse,
    );
  });

  test('parseWebhook', () {
    final raw = Uint8List.fromList(utf8.encode(fixture['rawBody'] as String));
    final parsed = parseWebhook(raw);
    expect(parsed['event'], 'p2p.delivery.created');
    expect((parsed['data'] as Map)['trackingId'], 'P2P-TEST-001');
  });
}
