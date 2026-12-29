// The fields and the refusal added after 2.5.0 on calls that already existed.

import 'dart:convert';

import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

import 'support/stub_server.dart';

final apiKey = 'wsp_staging_${'a' * 64}';

const product = <String, Object?>{
  'id': 'p1',
  'slug': 'shoe',
  'name': 'Shoe',
  'sku': null,
  'description': null,
  'images': <Object?>[],
  'category': <Object?>[],
  'attributes': <Object?>[],
  'options': <Object?>[],
  'variants': <Object?>[],
  'needsChoices': false,
  'takesPriceOffers': false,
  'weightGrams': 100,
  'updatedAt': '2026-12-20T00:00:00.000Z',
};

const checkout = <String, Object?>{
  'processor': 'paystack',
  'reference': 'ref-1',
  'charge_currency': 'NGN',
  'charge_amount': 10000,
};

void main() {
  late Stub stub;
  late WaysdropClient client;

  setUp(() async {
    stub = await Stub.start();
    client = WaysdropClient(apiKey: apiKey, baseUrl: stub.url);
  });

  tearDown(() async {
    client.close();
    await stub.close();
  });

  test('a key used with another body is a 409, sent once', () async {
    stub.handle = (_) => Answer.error(409, 'IDEMPOTENCY_KEY_REUSED');
    await expectLater(
        client.createDeliveryRequest({'origin': 'Ikeja, Lagos'},
            idempotencyKey: 'order-48291'),
        throwsA(isA<WaysdropException>()
            .having((e) => e.code, 'code', 'IDEMPOTENCY_KEY_REUSED')
            .having((e) => e.statusCode, 'statusCode', 409)));
    expect(stub.seen, hasLength(1));
  });

  test('a product reads its condition: value, null and missing', () {
    expect(
        StorefrontProduct.fromJson({...product, 'condition': 'USED'}).condition,
        'USED');
    expect(
        StorefrontProduct.fromJson({...product, 'condition': null}).condition,
        isNull);
    expect(StorefrontProduct.fromJson(product).condition, isNull);
  });

  test('a synced product sends its condition, null to clear, or nothing', () {
    Map<String, dynamic> sent(StorefrontSyncCondition? condition) => jsonDecode(
        jsonEncode(StorefrontSyncProduct(sku: 'BX', condition: condition)
            .toJson())) as Map<String, dynamic>;
    expect(sent(StorefrontSyncCondition.newItem),
        {'sku': 'BX', 'condition': 'NEW'});
    expect(
        sent(StorefrontSyncCondition.used), {'sku': 'BX', 'condition': 'USED'});
    expect(
        sent(StorefrontSyncCondition.clear), {'sku': 'BX', 'condition': null});
    expect(sent(null), {'sku': 'BX'});
  });

  test('a checkout reads its credit: value, null and missing', () {
    final credit = PaymentCheckoutResponse.fromJson({
      ...checkout,
      'credit': {'minor': '1000000', 'currency': 'NGN'},
    }).credit!;
    expect((credit.minor, credit.currency), ('1000000', 'NGN'));
    expect(
        PaymentCheckoutResponse.fromJson({...checkout, 'credit': null}).credit,
        isNull);
    expect(PaymentCheckoutResponse.fromJson(checkout).credit, isNull);
  });

  test('a display amount reads isStale and fromSnapshot when there', () {
    const local = {'currency': 'NGN', 'amount': 1};
    final flagged = DisplayMoneyLocal.fromJson(
        {...local, 'isStale': true, 'fromSnapshot': false});
    expect((flagged.isStale, flagged.fromSnapshot), (true, false));
    final plain = DisplayMoneyLocal.fromJson(local);
    expect((plain.isStale, plain.fromSnapshot), (null, null));
  });

  test('the new code lists', () {
    expect(paymentErrorStatus,
        {'PAYMENT_UNAVAILABLE': 422, 'TOP_UP_OVER_MAXIMUM': 422});
    expect(cancelDeliveryErrorStatus, {'DELIVERY_NOT_CANCELLABLE': 409});
    expect(commonErrorStatus['API_KEY_STORE_SUSPENDED'], 403);
    expect(multiStopErrorStatus['CURRENCY_UNAVAILABLE'], 422);
    expect(multiStopErrorStatus['PAYMENT_UNAVAILABLE'], 422);
  });
}
