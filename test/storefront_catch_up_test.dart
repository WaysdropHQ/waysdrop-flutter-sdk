import 'dart:convert';

import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

import 'support/stub_server.dart';

final apiKey = 'wsp_staging_${'a' * 64}';
const store = 'store-1';
const token = 'shopper-token-example';

Map<String, Object?> money(String minor) =>
    {'amountMinor': minor, 'currency': 'NGN'};

/// A success answer of the API.
Answer ok(Object? data) =>
    Answer(jsonEncode({'success': true, 'message': 'OK', 'data': data}));

Map<String, Object?> summary({bool isNew = true}) => {
      'orderId': 'order-1',
      'orderNumber': 'ORD-1',
      'branchId': store,
      'branchName': null,
      'status': 'CONFIRMED',
      'method': 'DELIVERY',
      'placedAt': '2026-12-10T10:00:00.000Z',
      'total': money('1550000'),
      'payment': 'PAID',
      if (isNew) 'checkoutId': 'checkout-1',
      if (isNew) 'paymentReference': null,
    };

Map<String, Object?> page(List<Object?> items, [String? nextCursor]) => {
      'items': items,
      'page': {'limit': 20, 'nextCursor': nextCursor},
    };

Matcher throwsApi(String code, int status) => throwsA(isA<WaysdropException>()
    .having((e) => e.code, 'code', code)
    .having((e) => e.statusCode, 'statusCode', status));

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

  /// The exception of the next call, answered with [reply].
  Future<WaysdropException> failure(Reply reply,
      [Future<Object?> Function()? call]) async {
    stub.handle = (_) => reply;
    try {
      await (call ?? () => client.storefront.orders.list(store))();
    } on WaysdropException catch (e) {
      return e;
    }
    throw StateError('the call did not fail');
  }

  test('orders.list sends its query and no shopper token', () async {
    stub.handle = (_) => ok(page([
          {...summary(), 'updatedAt': '2026-12-10T10:04:00.000Z'}
        ], 'next_1'));
    final orders = client.storefront.orders;
    final first = await orders.list(store,
        updatedSince: DateTime.parse('2026-12-01T01:00:00+01:00'), limit: 50);
    await orders.list(store,
        updatedSinceText: '2026-12-01T01:00:00+01:00',
        cursor: first.page.nextCursor);
    await orders.list(store);

    expect([for (final r in stub.seen) '${r.method} ${r.path}'],
        List.filled(3, 'GET /api/stores/$store/orders'));
    expect(stub.seen[0].uri.queryParameters,
        {'updatedSince': '2026-12-01T00:00:00.000Z', 'limit': '50'});
    expect(stub.seen[1].uri.queryParameters,
        {'updatedSince': '2026-12-01T01:00:00+01:00', 'cursor': 'next_1'});
    // A bare `+` would arrive as a space.
    expect(stub.seen[1].uri.query, contains('%2B01%3A00'));
    expect(stub.seen[2].uri.hasQuery, isFalse);
    for (final r in stub.seen) {
      expect(r.headers.containsKey('x-shopper-token'), isFalse);
      expect(r.bytes, isEmpty);
    }
    final order = first.items.single;
    expect(order.orderId, 'order-1');
    expect(order.updatedAt, '2026-12-10T10:04:00.000Z');
    expect(order.checkoutId, 'checkout-1');
    expect(order.paymentReference, isNull);
  });

  test('orders.list refuses two times and reports its errors', () async {
    await expectLater(
        client.storefront.orders.list(store,
            updatedSince: DateTime.utc(2026), updatedSinceText: '2026-01-01Z'),
        throwsArgumentError);
    expect(stub.seen, isEmpty);
    for (final (code, status) in const [
      ('VALIDATION_FAILED', 400),
      ('INVALID_CURSOR', 400),
      ('STORE_NOT_FOUND', 404),
    ]) {
      stub.handle = (_) => Answer.error(status, code);
      await expectLater(
          client.storefront.orders.list(store), throwsApi(code, status));
    }
    expect(stub.seen, hasLength(3));
  });

  test('signOut posts the token with no body and no idempotency key', () async {
    stub.handle = (_) => ok({'signedOut': true});
    await client.storefront.shoppers.signOut(store, shopperToken: token);
    final request = stub.seen.single;
    expect('${request.method} ${request.path}',
        'POST /api/stores/$store/shoppers/sign-out');
    expect(request.headers['x-shopper-token'], token);
    expect(request.headers.containsKey('idempotency-key'), isFalse);
    expect(request.bytes, isEmpty);
    expect(request.uri.hasQuery, isFalse);
  });

  test('signOut needs a token and tells an ended one from a busy server',
      () async {
    final shoppers = client.storefront.shoppers;
    await expectLater(
        shoppers.signOut(store, shopperToken: ''), throwsArgumentError);
    expect(stub.seen, isEmpty);

    stub.handle = (_) => Answer.error(401, 'SHOPPER_TOKEN_INVALID');
    await expectLater(shoppers.signOut(store, shopperToken: token),
        throwsApi('SHOPPER_TOKEN_INVALID', 401));
    final busy = await failure(
        Answer.error(503, 'SERVICE_BUSY', headers: {'Retry-After': '5'}),
        () => shoppers.signOut(store, shopperToken: token));
    expect(busy.code, 'SERVICE_BUSY');
    expect(busy.statusCode, 503);
    expect(busy.retryAfterSeconds, 5);
    // Sent once each: nothing is retried.
    expect(stub.seen, hasLength(2));
  });

  test('every common code arrives with its status and what to do', () async {
    for (final MapEntry(key: code, value: status)
        in commonErrorStatus.entries) {
      final e = await failure(Answer.error(status, code));
      expect(e.code, code);
      expect(e.statusCode, status, reason: code);
      expect(e.nextStep, 'Next for $code');
      expect(e.correlationId, 'corr-1');
      expect(e.errors, isEmpty);
    }
    expect(commonErrorStatus, hasLength(21));
  });

  test('a code added later still arrives, and PRICE_OFFER_LIMIT has no wait',
      () async {
    final unknown = await failure(Answer.error(418, 'BRAND_NEW_CODE'));
    expect(unknown.code, 'BRAND_NEW_CODE');
    expect(unknown.statusCode, 418);

    final limit = await failure(Answer.error(429, 'PRICE_OFFER_LIMIT',
        details: {'limit': 'TOO_MANY_LIVE'}));
    expect(limit.retryAfterSeconds, isNull);
    expect(limit.details!['limit'], 'TOO_MANY_LIVE');
  });

  test('PRICING_UNAVAILABLE keeps the status of the answer', () async {
    expect(multiStopErrorStatus['PRICING_UNAVAILABLE'], 422);
    expect(storefrontErrorStatus['PRICING_UNAVAILABLE'], 503);
    for (final status in [422, 503]) {
      final e = await failure(Answer.error(status, 'PRICING_UNAVAILABLE'));
      expect(e.statusCode, status);
    }
  });

  test('errors lists each wrong field and skips bad entries', () async {
    Future<List<String>> read(Map<String, Object?> details) async => [
          for (final problem in (await failure(
                  Answer.error(400, 'VALIDATION_FAILED', details: details)))
              .errors)
            '${problem.field}: ${problem.message}'
        ];

    const two = [
      {'field': 'items.0.quantity', 'message': 'must be at least 1'},
      {'field': 'currency', 'message': 'is required'},
    ];
    expect(await read({'errors': two}),
        ['items.0.quantity: must be at least 1', 'currency: is required']);
    expect(await read({}), isEmpty);
    expect(await read({'errors': null}), isEmpty);
    expect(await read({'errors': 'broken'}), isEmpty);
    expect(
        await read({
          'errors': [
            null,
            'text',
            {'field': 'a'},
            {'field': 'a', 'message': 2},
            {'field': 'b', 'message': 'ok', 'extra': true},
          ]
        }),
        ['b: ok']);
    // A nextStep that is not text is left out.
    final e = await failure(
        Answer.error(400, 'VALIDATION_FAILED', details: {'nextStep': 3}));
    expect(e.nextStep, isNull);
  });

  test('correlationId comes from the body, else the header', () async {
    const header = {'X-Correlation-Id': 'corr-header'};
    final ours =
        await failure(Answer.error(503, 'MAINTENANCE', headers: header));
    expect(ours.correlationId, 'corr-1');

    final proxy = await failure(
        const Answer('<html>Bad gateway</html>', status: 502, headers: header));
    expect(proxy.statusCode, 502);
    expect(proxy.code, isNull);
    expect(proxy.correlationId, 'corr-header');
    expect(proxy.nextStep, isNull);
    expect(proxy.errors, isEmpty);
  });

  test('shopper answers carry how long the sign-in lasts', () async {
    const life = {
      'expiresAt': '2026-12-10T10:30:00.000Z',
      'sessionEndsAt': '2026-12-10T12:00:00.000Z',
    };
    stub.handle = (_) => ok({'shopperToken': token, 'canOrder': true, ...life});
    final session = await client.storefront.shoppers.verify(
        store,
        const StorefrontVerifyRequest(
            contact: StorefrontPhone('+2348000000000'),
            loginId: 'login-1',
            code: '000000'));
    expect(session.sessionEndsAt, life['sessionEndsAt']);

    stub.handle = (_) => ok({
          'name': null,
          'phone': null,
          'email': null,
          'canOrder': false,
          'orders': page([summary(isNew: false)]),
          ...life,
        });
    final me = await client.storefront.shoppers.me(store, shopperToken: token);
    expect(me.expiresAt, life['expiresAt']);
    expect(me.sessionEndsAt, life['sessionEndsAt']);
    expect(me.orders.items.single.checkoutId, isNull);
  });

  test('a placed order carries the payment it belongs to', () async {
    stub.handle = (_) => ok({
          'orders': <Object>[],
          'total': money('100'),
          'dueNow': money('100'),
          'dueOnDelivery': money('0'),
          'paymentUrl': null,
          'cancelUrlUsed': null,
          'payBefore': null,
          'checkoutId': 'checkout-1',
          'paymentReference': 'PAY-1',
        });
    final placed = await client.storefront.orders.create(
      store,
      const StorefrontCreateOrderRequest(
        items: [StorefrontBagItem.variant('v1', quantity: 1)],
        delivery: StorefrontPickup(),
        expectedTotalMinor: '100',
        currency: 'NGN',
        returnUrl: 'https://shop.example/thanks',
        cancelUrl: 'https://shop.example/bag',
      ),
      shopperToken: token,
      idempotencyKey: 'checkout-key',
    );
    expect(placed.checkoutId, 'checkout-1');
    expect(placed.paymentReference, 'PAY-1');
  });

  test('new catalogue, stock and quote fields, with and without them', () {
    final hours = {
      'openNow': false,
      'takingOrders': false,
      'opensAt': null,
      'timezone': 'Africa/Lagos',
      'openingHours': <Object>[],
    };
    expect(StorefrontHours.fromJson(hours).closedUntil, isNull);
    expect(
        StorefrontHours.fromJson(
            {...hours, 'closedUntil': '2026-12-27T07:00:00.000Z'}).closedUntil,
        '2026-12-27T07:00:00.000Z');

    final old = StorefrontLatLng.fromJson({'lat': 6.5, 'lng': 3.4});
    expect(old.lon, 3.4);
    expect(const StorefrontLatLng(lat: 6.5, lng: 3.4).lon, 3.4);
    expect(StorefrontLatLng.fromJson({'lat': 6.5, 'lng': 3.4, 'lon': 3.4}).lon,
        3.4);

    final row = StorefrontBranchStock.fromJson({
      'productId': null,
      'variantId': null,
      'branchProductId': 'branch-product',
      'branchVariantId': null,
      'sku': null,
      'available': 1,
      'stockState': 'LOW_STOCK',
    });
    expect(row.branchProductId, 'branch-product');
    expect(row.branchVariantId, isNull);

    final opening = StorefrontShipmentOpening.fromJson({
      'isOpenNow': false,
      'opensAt': null,
      'opensLabel': null,
      'closedUntil': '2026-12-27T07:00:00.000Z',
      'closedUntilLabel': 'Sun 27 Dec, 8:00 AM',
    });
    expect(opening.closedUntilLabel, 'Sun 27 Dec, 8:00 AM');
    expect(opening.closedUntil, '2026-12-27T07:00:00.000Z');

    final offer = {
      'id': null,
      'name': null,
      'code': null,
      'mechanic': 'DISCOUNT',
      'saving': money('100'),
    };
    expect(StorefrontAppliedOffer.fromJson(offer).kind, 'DISCOUNT');
    expect(StorefrontAppliedOffer.fromJson({...offer, 'kind': 'NEW_KIND'}).kind,
        'NEW_KIND');
    final progress = StorefrontOfferProgress.fromJson({
      'offerId': 'offer-1',
      'kind': 'BXGY',
      'mechanic': 'BXGY',
      'text': 'Add one more',
      'moreUnits': 1,
      'moreAmount': null,
      'progressBps': 5000,
    });
    expect(progress.kind, 'BXGY');
  });

  test('resendCollectionLink posts no body and says where the link went',
      () async {
    stub.handle = (_) => ok({
          'sentTo': ['SMS', 'A_NEW_CHANNEL'],
          'expiresAt': '2026-12-10T10:30:00.000Z',
        });
    final inNaira = WaysdropClient(
        apiKey: apiKey, baseUrl: stub.url, displayCurrency: 'NGN');
    addTearDown(inNaira.close);
    final sent = await inNaira.resendCollectionLink('delivery-1');
    final request = stub.seen.single;
    expect('${request.method} ${request.path}',
        'POST /api/deliveries/delivery-1/collection-link');
    expect(request.headers['api-key'], apiKey);
    expect(request.bytes, isEmpty);
    expect(request.uri.hasQuery, isFalse);
    expect(sent.sentTo, ['SMS', 'A_NEW_CHANNEL']);
    expect(sent.expiresAt, '2026-12-10T10:30:00.000Z');
  });

  test('resendCollectionLink reports why no link was sent', () async {
    Future<WaysdropException> resend(String code,
            [Map<String, Object?> details = const {}]) =>
        failure(
            Answer.error(collectionLinkErrorStatus[code]!, code,
                details: details),
            () => client.resendCollectionLink('delivery-1'));

    final limit = await resend('COLLECTION_LINK_LIMIT', {'retryAfterSec': 42});
    expect(limit.statusCode, 429);
    expect(limit.details!['retryAfterSec'], 42);
    // This answer has no `Retry-After` header.
    expect(limit.retryAfterSeconds, isNull);

    final done =
        await resend('COLLECTION_LINK_NOT_NEEDED', {'reason': 'NO_CONTACT'});
    expect(done.statusCode, 409);
    expect(done.reason, 'NO_CONTACT');
    // Sent once each: nothing is retried.
    expect(stub.seen, hasLength(2));
  });

  test('createDeliveryRequest answers with the engine, payment and quote',
      () async {
    final debit = {'amount': money('100'), 'covers': money('100')};
    stub.handle = (_) => ok({
          'id': 'p2p-1',
          'status': 'PENDING',
          'engine': 'V2',
          'payment': {
            'status': 'PAID',
            'method': 'WALLET',
            'walletChannel': 'MERCHANT',
            'reference': 'PAY-1',
            'due': money('100'),
            'debits': [debit],
            'packageValue': {
              'amount': money('200'),
              'debits': [debit],
            },
          },
          'quote': {'total': money('100')},
        });
    final created = await client.createDeliveryRequest({});
    expect(created.engine, 'V2');
    final payment = created.payment!;
    expect(payment.method, 'WALLET');
    expect(payment.walletChannel, 'MERCHANT');
    expect(payment.reference, 'PAY-1');
    expect(payment.due!.amountMinor, '100');
    expect(payment.debits!.single.covers.amountMinor, '100');
    expect(payment.packageValue!.amount.amountMinor, '200');
    expect(created.quote!.total!.currency, 'NGN');

    // A retry that owed nothing, then an older delivery's answer.
    stub.handle = (_) => ok({
          'id': 'p2p-1',
          'status': 'PENDING',
          'engine': 'V2',
          'payment': {'status': 'PAID'},
          'quote': {'total': null},
        });
    final replay = await client.createDeliveryRequest({});
    expect(replay.payment!.method, isNull);
    expect(replay.payment!.debits, isNull);
    expect(replay.quote!.total, isNull);

    stub.handle = (_) => ok({'id': 'p2p-0', 'status': 'PENDING'});
    final older = await client.createDeliveryRequest({});
    expect([older.engine, older.payment, older.quote], everyElement(isNull));
  });
}
