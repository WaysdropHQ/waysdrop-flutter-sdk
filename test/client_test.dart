import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:waysdrop/src/errors.dart';
import 'package:waysdrop/src/types.dart';
import 'package:waysdrop/src/webhooks.dart';

void main() {
  late Map<String, dynamic> fixture;

  setUp(() {
    final path = 'test/fixtures/signature.json';
    fixture = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  });

  test('validateApiKey rejects bad keys', () {
    expect(() => validateApiKey('bad'), throwsArgumentError);
    expect(() => validateApiKey(fixture['apiKey'] as String), returnsNormally);
  });

  test('inferBaseUrl', () {
    expect(inferBaseUrl(fixture['apiKey'] as String),
        'https://staging-api.waysdrop.com');
  });

  test('verifySignature', () {
    final raw = Uint8List.fromList(utf8.encode(fixture['rawBody'] as String));
    expect(
      verifySignature(
          raw, fixture['signature'] as String, fixture['apiKey'] as String),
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
    expect(parsed.event, 'p2p.delivery.created');
    expect(parsed.data['trackingId'], 'P2P-TEST-001');
  });

  test('a removed size surfaces as WaysdropException.code', () {
    final err = WaysdropException('Package size is no longer accepted',
        statusCode: 400,
        details: {'code': 'PACKAGE_SIZE_REMOVED', 'field': 'size'});
    expect(err.code, 'PACKAGE_SIZE_REMOVED');
    expect(WaysdropException('x', statusCode: 500).code, isNull);
  });

  test('package reads weightDetail and sends weight {value, unit}', () {
    final pkg = DeliveryPackage.fromJson({
      'id': 'p1',
      'name': 'Rice',
      'quantity': 1,
      'weight': '22.67962',
      'value': '0',
      'weightDetail': {
        'kg': '22.67962',
        'display': {'value': '50', 'unit': 'lb'},
      },
    });
    expect(pkg.weightDetail!.displayUnit, PackageWeightUnit.lb);
    expect(pkg.weightDetail!.displayValue, '50');
    expect(
        const PackageWeightInput(value: '2.5', unit: PackageWeightUnit.t)
            .toJson(),
        {'value': '2.5', 'unit': 't'});
  });
}
