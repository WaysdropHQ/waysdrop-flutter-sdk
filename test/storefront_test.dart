import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

final apiKey = 'wsp_staging_${'a' * 64}';
const store = '0193b2f4-0000-7000-8000-00000000b001';
const branch = '0193b2f4-0000-7000-8000-00000000b002';
const order = '0193b2f4-0000-7000-8000-00000000f001';
const token = 'shopper-token-example';

Map<String, dynamic> money(String minor) =>
    {'amountMinor': minor, 'currency': 'NGN'};

Map<String, dynamic> ok(Object? data) =>
    {'success': true, 'message': 'OK', 'data': data};

Map<String, dynamic> emptyPage() => ok({
      'items': <Object>[],
      'page': {'limit': 20, 'nextCursor': null},
    });

Map<String, dynamic> apiError(
        int status, String message, Map<String, dynamic> details) =>
    {
      'statusCode': status,
      'correlationId': 'corr-1',
      'method': 'POST',
      'timestamp': '2026-12-21T10:00:00.000Z',
      'path': '/api/stores',
      'message': message,
      'details': details,
    };

/// A client whose HTTP answers [status] + [payload] and records each request.
class Stub {
  Stub(this.status, this.payload, {this.headers = const {}});

  final int status;
  final Object? payload;
  final Map<String, String> headers;
  final requests = <http.Request>[];

  WaysdropClient client({String? displayCurrency}) => WaysdropClient(
        apiKey: apiKey,
        displayCurrency: displayCurrency,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(jsonEncode(payload), status,
              headers: {'content-type': 'application/json', ...headers});
        }),
      );

  /// "METHOD /path?query" of every request.
  List<String> get lines => [
        for (final r in requests)
          '${r.method} ${r.url.path}${r.url.hasQuery ? '?${r.url.query}' : ''}'
      ];

  Map<String, dynamic> body(int i) =>
      jsonDecode(requests[i].body) as Map<String, dynamic>;
}

StorefrontCreateOrderRequest orderBody() => const StorefrontCreateOrderRequest(
      items: [StorefrontBagItem.variant('v1', quantity: 1)],
      delivery: StorefrontDeliveryNow(
        address: StorefrontAddressInput(address: '1 Example Road'),
        speed: StorefrontDeliverySpeed.standard,
      ),
      expectedTotalMinor: '2650000',
      currency: 'NGN',
      returnUrl: 'https://shop.example/thanks',
      cancelUrl: 'https://shop.example/bag',
    );

Map<String, dynamic> fixture(String type) =>
    jsonDecode(File('test/fixtures/webhooks/v2/$type.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  // 1. Catalogue reads: paths, query, no display currency, no shopper header, no body.
  test('catalogue reads never add the display currency', () async {
    final stub = Stub(200, emptyPage());
    final sf = stub.client(displayCurrency: 'USD').storefront;
    await sf.catalogue.listStores(limit: 5, cursor: 'abc_-1');
    await sf.catalogue.listBranches(store);
    await sf.catalogue.listOffers(store, currency: 'GHS');
    await sf.stock.list(store, branch, limit: 50);
    expect(stub.lines, [
      'GET /api/stores?limit=5&cursor=abc_-1',
      'GET /api/stores/$store/branches',
      'GET /api/stores/$store/offers?currency=GHS',
      'GET /api/stores/$store/branches/$branch/stock?limit=50',
    ]);
    for (final r in stub.requests) {
      expect(r.headers.containsKey('X-Shopper-Token'), isFalse);
      expect(r.body, isEmpty);
      expect(r.headers['api-key'], apiKey);
    }
  });

  test('a store profile decodes (open enums, null hours)', () async {
    final stub = Stub(
        200,
        ok({
          'id': store,
          'name': 'Example Store',
          'tag': null,
          'tagline': null,
          'logo': null,
          'description': null,
          'currency': 'NGN',
          'support': {'email': null, 'phone': null},
          'returnPolicy': {
            'accepted': true,
            'windowDays': 7,
            'note': null,
            'paidBy': 'SOMETHING_NEW',
            'storeShareBps': null,
          },
          'openNow': null,
          'takingOrders': true,
          'opensAt': null,
          'timezone': 'Africa/Lagos',
          'openingHours': [
            {'day': 'MONDAY', 'opens': '08:00', 'closes': '18:00'}
          ],
          'updatedAt': '2026-12-21T10:00:00.000Z',
        }));
    final got = await stub.client().storefront.catalogue.getStore(store);
    expect(got.id, store);
    expect(got.hours.openNow, isNull);
    expect(got.hours.openingHours.single.day, 'MONDAY');
    expect(got.returnPolicy!.paidBy, 'SOMETHING_NEW');
  });

  // 2. listProducts encoding.
  test('listProducts encodes tags, ids and updatedSince', () async {
    final stub = Stub(200, emptyPage());
    final sf = stub.client(displayCurrency: 'USD').storefront;
    await sf.catalogue.listProducts(
      store,
      ListStorefrontProductsParams(
        limit: 10,
        q: 'trail shoe',
        category: 'Shoes',
        tags: const [
          StorefrontAttribute(key: 'range', value: 'Active'),
          StorefrontAttribute(key: 'fit', value: 'Wide & long'),
        ],
        ids: const ['id-1', 'id-2'],
        updatedSince: DateTime.parse('2026-12-01T01:00:00+01:00'),
        currency: 'NGN',
      ),
    );
    await sf.catalogue.listProducts(store);
    final uri = stub.requests[0].url;
    expect(uri.path, '/api/stores/$store/products');
    expect(uri.queryParametersAll['tag'], ['range=Active', 'fit=Wide & long']);
    expect(uri.queryParametersAll['ids'], ['id-1,id-2']);
    expect(
        uri.queryParametersAll['updatedSince'], ['2026-12-01T00:00:00.000Z']);
    expect(uri.queryParametersAll['limit'], ['10']);
    expect(uri.queryParametersAll['q'], ['trail shoe']);
    expect(uri.queryParametersAll['category'], ['Shoes']);
    expect(uri.queryParametersAll['currency'], ['NGN']);
    expect(uri.queryParameters.containsKey('displayCurrency'), isFalse);
    // Nothing set: no query at all.
    expect(stub.lines[1], 'GET /api/stores/$store/products');
  });

  // 3. getProduct escapes idOrSlug.
  test('getProduct escapes the id or slug', () async {
    final stub = Stub(200, ok(null));
    // The stub's answer is not a product: only the request matters here.
    await stub
        .client()
        .storefront
        .catalogue
        .getProduct(store, 'trail shoe/2', currency: 'NGN')
        .then<void>((_) {}, onError: (_) {});
    expect(stub.lines.single,
        'GET /api/stores/$store/products/trail%20shoe%2F2?currency=NGN');
  });

  // 4. stock.set.
  test('stock.set sends PUT items with the key and returns the row results',
      () async {
    final result = {
      'updated': 1,
      'unchanged': 0,
      'conflicts': 1,
      'failed': 0,
      'items': [
        {'index': 0, 'status': 'UPDATED', 'available': 7, 'error': null},
        {
          'index': 1,
          'status': 'CONFLICT',
          'available': 2,
          'error': {'code': 'STOCK_CHANGED', 'message': 'The count changed.'},
        },
        {
          'index': 2,
          'status': 'BRAND_NEW_STATUS',
          'available': null,
          'error': {'code': 'SOMETHING_NEW', 'message': 'x'},
        },
      ],
    };
    final stub = Stub(200, ok(result));
    final out = await stub.client(displayCurrency: 'USD').storefront.stock.set(
          store,
          branch,
          const [
            StorefrontStockRow.bySku('BX-M-BLK', available: 7, expected: 5),
            StorefrontStockRow.byVariantId(
                '0193b2f4-0000-7000-8000-00000000e301',
                available: 4,
                expected: 3),
            StorefrontStockRow.byProductId(
                '0193b2f4-0000-7000-8000-00000000e201',
                available: 9),
          ],
          idempotencyKey: 'stock-2026-12-21T10:00',
        );
    expect(out.updated, 1);
    expect(out.items[1].error!.code, 'STOCK_CHANGED');
    // Open enums: an unknown status and code still parse.
    expect(out.items[2].status, 'BRAND_NEW_STATUS');
    final req = stub.requests.single;
    expect(stub.lines.single, 'PUT /api/stores/$store/branches/$branch/stock');
    expect(req.headers['Idempotency-Key'], 'stock-2026-12-21T10:00');
    expect(stub.body(0), {
      'items': [
        {'sku': 'BX-M-BLK', 'available': 7, 'expected': 5},
        {
          'variantId': '0193b2f4-0000-7000-8000-00000000e301',
          'available': 4,
          'expected': 3
        },
        {'productId': '0193b2f4-0000-7000-8000-00000000e201', 'available': 9},
      ],
    });
  });

  // 5. syncProducts.
  test('syncProducts posts the body with the key', () async {
    final stub = Stub(
        200,
        ok({
          'created': 1,
          'updated': 0,
          'unchanged': 0,
          'failed': 0,
          'items': [
            {
              'index': 0,
              'sku': 'BX-M-BLK',
              'status': 'CREATED',
              'productId': 'p1',
              'imagesPending': true,
              'error': null,
            }
          ],
        }));
    final out = await stub.client().storefront.catalogue.syncProducts(
          store,
          const StorefrontProductSyncRequest(products: [
            StorefrontSyncProduct(
              sku: 'BX-M-BLK',
              name: 'Trail shoe',
              price:
                  StorefrontSyncPrice(amountMinor: '2500000', currency: 'NGN'),
              variants: [StorefrontSyncVariant(options: {})],
            ),
          ]),
          idempotencyKey: 'sync-1',
        );
    expect(out.items.single.productId, 'p1');
    expect(stub.lines.single, 'POST /api/stores/$store/products/sync');
    expect(stub.requests.single.headers['Idempotency-Key'], 'sync-1');
    expect(stub.body(0), {
      'products': [
        {
          'sku': 'BX-M-BLK',
          'name': 'Trail shoe',
          'price': {'amountMinor': '2500000', 'currency': 'NGN'},
          // An empty options map is sent as {}.
          'variants': [
            {'options': <String, String>{}}
          ],
        }
      ],
    });
  });

  // 6. A malformed key fails with zero requests, on all four writes.
  test('a bad idempotency key sends nothing', () async {
    final stub = Stub(200, ok(null));
    final sf = stub.client().storefront;
    for (final key in ['', 'has space', 'x' * 256, 'é', 'key\n']) {
      final calls = <Future<Object?> Function()>[
        () => sf.stock.set(
            store, branch, const [StorefrontStockRow.bySku('A', available: 1)],
            idempotencyKey: key),
        () => sf.orders.create(store, orderBody(),
            shopperToken: token, idempotencyKey: key),
        () => sf.returns.book(
            store,
            order,
            const StorefrontReturnBookRequest(
                quoteId: 'q1', reason: StorefrontReturnReason.damaged),
            shopperToken: token,
            idempotencyKey: key),
        () => sf.catalogue.syncProducts(
            store, const StorefrontProductSyncRequest(products: []),
            idempotencyKey: key),
      ];
      for (final call in calls) {
        await expectLater(call(), throwsA(isA<ArgumentError>()),
            reason: 'key "$key" was accepted');
      }
    }
    expect(stub.requests, isEmpty);
  });

  // 7. Sign-in, then me with X-Shopper-Token (and the token is not in the URL).
  test('shopper sign-in then me with the token header', () async {
    final stub = Stub(
        200,
        ok({
          'loginId': 'login-1',
          'channel': 'sms',
          'expiresInSeconds': 300,
          'shopperToken': 'tok-123',
          'expiresAt': '2026-12-21T12:00:00.000Z',
          'canOrder': true,
          'name': null,
          'phone': '+2348000000000',
          'email': null,
          'orders': {
            'items': <Object>[],
            'page': {'limit': 5, 'nextCursor': null},
          },
        }));
    final sf = stub.client().storefront;
    final sent = await sf.shoppers.sendCode(
        store,
        const StorefrontLoginCodeRequest(
            contact: StorefrontPhone('+2348000000000'),
            shopperIp: '203.0.113.7'));
    expect(sent.loginId, 'login-1');
    final session = await sf.shoppers.verify(
        store,
        StorefrontVerifyRequest(
            contact: const StorefrontEmail('shopper@example.com'),
            loginId: sent.loginId,
            code: '123456'));
    // A log line cannot leak the token.
    expect(session.toString(), isNot(contains('tok-123')));
    final me = await sf.shoppers
        .me(store, shopperToken: session.shopperToken, limit: 5);
    expect(me.canOrder, isTrue);
    expect(stub.lines, [
      'POST /api/stores/$store/shoppers/login-code',
      'POST /api/stores/$store/shoppers/verify',
      'GET /api/stores/$store/shoppers/me?limit=5',
    ]);
    expect(
        stub.body(0), {'phone': '+2348000000000', 'shopperIp': '203.0.113.7'});
    expect(stub.body(1), {
      'email': 'shopper@example.com',
      'loginId': 'login-1',
      'code': '123456'
    });
    expect(stub.requests[0].headers.containsKey('X-Shopper-Token'), isFalse);
    expect(stub.requests[2].headers['X-Shopper-Token'], 'tok-123');
    expect(stub.requests[2].url.toString(), isNot(contains('tok-123')));
  });

  // 8. A required token that is empty fails with zero requests.
  test('an empty shopper token is refused before any request', () async {
    final stub = Stub(200, ok(null));
    final sf = stub.client().storefront;
    final calls = <Future<Object?> Function()>[
      () => sf.shoppers.me(store, shopperToken: ''),
      () => sf.orders
          .create(store, orderBody(), shopperToken: '', idempotencyKey: 'k1'),
      () => sf.returns.get(store, order, shopperToken: ''),
      () => sf.returns.quote(
          store,
          order,
          const StorefrontReturnQuoteRequest(
              items: [], reason: StorefrontReturnReason.other),
          shopperToken: ''),
      () => sf.orders.quote(
          store,
          const StorefrontQuoteRequest(
              items: [StorefrontBagItem.product('p1', quantity: 1)]),
          shopperToken: ''),
      () => sf.orders.get(store, order, shopperToken: ''),
    ];
    for (final call in calls) {
      await expectLater(
          call(),
          throwsA(isA<ArgumentError>().having(
              (e) => e.toString(),
              'message',
              contains(
                  'shopperToken is required: sign the shopper in first'))));
    }
    expect(stub.requests, isEmpty);
  });

  // 9. orders.quote and orders.get send the header only when given.
  test('quote and order reads take the token only when given', () async {
    final stub = Stub(200, ok(null));
    final sf = stub.client().storefront;
    const bag = StorefrontQuoteRequest(
        items: [StorefrontBagItem.variant('v1', quantity: 2)],
        delivery: StorefrontPickup());
    Future<void> swallow(Future<Object?> f) =>
        f.then<void>((_) {}, onError: (_) {});
    // The stub's answer is not a quote or an order: only the requests matter here.
    await swallow(sf.orders.quote(store, bag));
    await swallow(sf.orders.quote(store, bag, shopperToken: token));
    await swallow(sf.orders.get(store, order));
    await swallow(sf.orders.get(store, order, shopperToken: token));
    expect([for (final r in stub.requests) r.headers['X-Shopper-Token']],
        [null, token, null, token]);
    expect(stub.requests[0].url.path, '/api/stores/$store/quote');
    expect(stub.lines[2], 'GET /api/stores/$store/orders/$order');
    expect(stub.body(0), {
      'items': [
        {'variantId': 'v1', 'quantity': 2}
      ],
      'delivery': {'method': 'PICKUP'},
    });
  });

  // 10. orders.create sends both headers and the body as given.
  test('orders.create sends both headers and the body', () async {
    final stub = Stub(
        201,
        ok({
          'orders': [
            {
              'orderId': order,
              'orderNumber': 'WD-1',
              'branchId': branch,
              'status': 'PENDING_PAYMENT',
              'total': money('2650000'),
            }
          ],
          'total': money('2650000'),
          'dueNow': money('2650000'),
          'dueOnDelivery': money('0'),
          'paymentUrl': 'https://pay.example/checkout/abc',
          'cancelUrlUsed': true,
          'payBefore': '2026-12-21T10:30:00.000Z',
        }));
    final out =
        await stub.client(displayCurrency: 'USD').storefront.orders.create(
              store,
              orderBody(),
              shopperToken: token,
              idempotencyKey: 'checkout-7f3a',
            );
    expect(out.paymentUrl, 'https://pay.example/checkout/abc');
    expect(out.orders.single.orderId, order);
    final req = stub.requests.single;
    expect(stub.lines.single, 'POST /api/stores/$store/orders');
    expect(req.headers['X-Shopper-Token'], token);
    expect(req.headers['Idempotency-Key'], 'checkout-7f3a');
    expect(stub.body(0), {
      'items': [
        {'variantId': 'v1', 'quantity': 1}
      ],
      'delivery': {
        'method': 'DELIVERY',
        'address': {'address': '1 Example Road'},
        'speed': 'STANDARD',
      },
      'expectedTotalMinor': '2650000',
      'currency': 'NGN',
      'returnUrl': 'https://shop.example/thanks',
      'cancelUrl': 'https://shop.example/bag',
    });
  });

  test('request shapes cannot name two things', () {
    expect(
        const StorefrontBagItem.variant('v1', quantity: 1, productId: 'p1')
            .toJson(),
        {'variantId': 'v1', 'productId': 'p1', 'quantity': 1});
    expect(const StorefrontBagItem.product('p1', quantity: 3).toJson(),
        {'productId': 'p1', 'quantity': 3});
    expect(
        const StorefrontDeliveryScheduled(
                date: '2026-12-24', slot: '10:00-12:00', notes: 'Gate B')
            .toJson(),
        {
          'method': 'DELIVERY',
          'speed': 'SCHEDULED',
          'date': '2026-12-24',
          'slot': '10:00-12:00',
          'notes': 'Gate B',
        });
    expect(const StorefrontPickup(branchId: branch).toJson(),
        {'method': 'PICKUP', 'branchId': branch});
  });

  // 11. Returns: the three paths and headers.
  test('returns status, quote and book paths', () async {
    final stub = Stub(200, ok(null));
    final r = stub.client().storefront.returns;
    Future<void> swallow(Future<Object?> f) =>
        f.then<void>((_) {}, onError: (_) {});
    // The stub's answer is not a return: only the requests matter here.
    await swallow(r.get(store, order, shopperToken: token));
    await swallow(r.quote(
        store,
        order,
        const StorefrontReturnQuoteRequest(
            items: [StorefrontReturnQuoteItem(orderItemId: 'i1', quantity: 1)],
            reason: StorefrontReturnReason.damaged),
        shopperToken: token));
    await swallow(r.book(
        store,
        order,
        const StorefrontReturnBookRequest(
            quoteId: 'q1', reason: StorefrontReturnReason.damaged),
        shopperToken: token,
        idempotencyKey: 'return-q1'));
    final path = '/api/stores/$store/orders/$order/return';
    expect(stub.lines, ['GET $path', 'POST $path/quote', 'POST $path']);
    expect(stub.requests[2].headers['Idempotency-Key'], 'return-q1');
    expect(stub.requests[0].headers.containsKey('Idempotency-Key'), isFalse);
    expect(stub.body(1), {
      'items': [
        {'orderItemId': 'i1', 'quantity': 1}
      ],
      'reason': 'DAMAGED',
    });
    expect(stub.body(2), {'quoteId': 'q1', 'reason': 'DAMAGED'});
    for (final req in stub.requests) {
      expect(req.headers['X-Shopper-Token'], token);
    }
  });

  // Price offers: paths, headers and bodies; nothing is sent without a token or
  // a key.
  test('price offers send the right paths, headers and bodies', () async {
    final offer = {
      'id': 'o1',
      'status': 'ACCEPTED',
      'branchId': store,
      'productId': 'p1',
      'variantId': 'v1',
      'name': 'Shirt',
      'image': null,
      'variantNames': ['Red'],
      'options': <Object>[],
      'quantity': 2,
      'listUnitPrice': money('1000000'),
      'shopperLastPrice': money('900000'),
      'storeLastPrice': money('950000'),
      'agreedUnitPrice': money('950000'),
      'replyBy': null,
      'holdUntil': '2026-12-24T10:00:00.000Z',
      'windows': {
        'storeReplyHours': 24,
        'customerReplyHours': 24,
        'holdHours': 24
      },
      'declineReason': null,
      'counterRange': null,
      'actions': ['WITHDRAW'],
      'canOrder': true,
      'orderId': null,
      'tryAgain': null,
      'history': [
        {
          'by': 'SHOPPER',
          'action': 'OFFER',
          'unitPrice': money('900000'),
          'at': '2026-12-23T10:00:00.000Z'
        }
      ],
      'createdAt': '2026-12-23T10:00:00.000Z',
    };
    final stub = Stub(200, ok(offer));
    final po = stub.client(displayCurrency: 'USD').storefront.priceOffers;
    final got = await po.get(store, 'o1', shopperToken: token);
    expect(got.canOrder, isTrue);
    expect(got.agreedUnitPrice!.amountMinor, '950000');
    expect(got.history.single.by, 'SHOPPER');
    await po.make(
        store,
        const StorefrontMakePriceOfferRequest(
            item: StorefrontPriceOfferItem.variant('v1', quantity: 2),
            unitPriceMinor: '900000'),
        shopperToken: token,
        idempotencyKey: 'offer-1');
    await po.accept(store, 'o1',
        shopperToken: token, idempotencyKey: 'offer-1');
    await po.counter(store, 'o1',
        unitPriceMinor: '950000',
        shopperToken: token,
        idempotencyKey: 'offer-1');
    await po.decline(store, 'o1',
        shopperToken: token, idempotencyKey: 'offer-1');
    await po.decline(store, 'o1',
        reason: StorefrontPriceOfferDeclineReason.priceTooHigh,
        note: 'n',
        shopperToken: token,
        idempotencyKey: 'offer-1');
    await po.withdraw(store, 'o1',
        shopperToken: token, idempotencyKey: 'offer-1');
    const at = '/api/stores/$store/price-offers';
    expect(stub.lines, [
      'GET $at/o1',
      'POST $at',
      'POST $at/o1/accept',
      'POST $at/o1/counter',
      'POST $at/o1/decline',
      'POST $at/o1/decline',
      'POST $at/o1/withdraw',
    ]);
    for (final (i, r) in stub.requests.indexed) {
      expect(r.headers['X-Shopper-Token'], token);
      expect(r.headers['Idempotency-Key'], i == 0 ? null : 'offer-1');
    }
    expect(stub.body(1),
        {'variantId': 'v1', 'quantity': 2, 'unitPriceMinor': '900000'});
    expect(stub.body(3), {'unitPriceMinor': '950000'});
    expect(stub.body(4), <String, dynamic>{});
    expect(stub.body(5), {'reason': 'PRICE_TOO_HIGH', 'note': 'n'});

    final sent = stub.requests.length;
    await expectLater(
        () => po.get(store, 'o1', shopperToken: ''), throwsArgumentError);
    await expectLater(
        () => po.accept(store, 'o1',
            shopperToken: token, idempotencyKey: 'bad key'),
        throwsArgumentError);
    expect(stub.requests.length, sent);

    final page = Stub(200, emptyPage());
    await page
        .client()
        .storefront
        .priceOffers
        .list(store, shopperToken: token, limit: 5);
    expect(page.lines, ['GET $at?limit=5']);
  });

  test('price offer bounds, and a bag item with its price offer', () async {
    final stub = Stub(
        200,
        ok({
          'productId': 'p1',
          'variantId': null,
          'quantity': 1,
          'listUnitPrice': money('1000000'),
          'minUnitPrice': money('500000'),
          'maxUnitPrice': money('990000'),
          'step': money('100'),
          'triesLeft': {'left': 3, 'max': 3, 'from': null},
          'windows': {
            'storeReplyHours': 24,
            'customerReplyHours': 24,
            'holdHours': 24
          },
        }));
    final b = await stub.client().storefront.priceOffers.bounds(
        store, const StorefrontPriceOfferItem.product('p1', quantity: 1),
        shopperToken: token);
    expect(b.triesLeft.left, 3);
    expect(stub.lines,
        ['GET /api/stores/$store/price-offers/bounds?productId=p1&quantity=1']);
    expect(
        const StorefrontBagItem.variant('v1', quantity: 2, priceOfferId: 'o1')
            .toJson(),
        {'variantId': 'v1', 'quantity': 2, 'priceOfferId': 'o1'});
  });

  // 12. Errors: details.code, extras, Retry-After.
  test('errors carry the code, extras and Retry-After', () async {
    final changed = Stub(
        409,
        apiError(409, 'The total changed.',
            {'code': 'TOTAL_CHANGED', 'total': money('2700000')}));
    await expectLater(
      changed
          .client()
          .storefront
          .orders
          .create(store, orderBody(), shopperToken: token, idempotencyKey: 'k'),
      throwsA(isA<WaysdropException>()
          .having((e) => e.code, 'code', 'TOTAL_CHANGED')
          .having((e) => e.statusCode, 'status', 409)
          .having((e) => e.details!['total'], 'total', money('2700000'))),
    );
    final limited = Stub(
        429, apiError(429, 'Too many codes.', {'code': 'LOGIN_RATE_LIMITED'}),
        headers: {'Retry-After': '60'});
    await expectLater(
      limited.client().storefront.shoppers.sendCode(
          store,
          const StorefrontLoginCodeRequest(
              contact: StorefrontEmail('shopper@example.com'))),
      throwsA(isA<WaysdropException>()
          .having((e) => e.code, 'code', 'LOGIN_RATE_LIMITED')
          .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 60)),
    );
  });

  // 13. storefrontErrorStatus agrees with the multi-stop map on shared codes.
  test('storefrontErrorStatus agrees with multiStopErrorStatus', () {
    expect(storefrontErrorStatus.length, 71);
    storefrontErrorStatus.forEach((code, status) {
      // The one code whose status differs: 422 on deliveries, 503 here.
      if (code == 'PRICING_UNAVAILABLE') return;
      expect(status, inInclusiveRange(400, 599), reason: code);
      final shared = multiStopErrorStatus[code];
      if (shared != null) expect(status, shared, reason: code);
    });
    expect(storefrontErrorStatus['SHOPPER_TOKEN_INVALID'], 401);
    expect(storefrontErrorStatus['STORE_NOT_TRADING'], 403);
    expect(storefrontErrorStatus['PAYMENT_START_FAILED'], 503);
    // Checkout confirm and buy-now session create answer 409, not 422.
    expect(storefrontErrorStatus['INSUFFICIENT_STOCK'], 409);
  });

  // 14. Webhooks: the six fixtures parse into the typed event; the type check
  // accepts each and refuses the rest.
  test('webhook fixtures parse into the typed event', () {
    expect(storefrontWebhookEventTypes, [
      'product.updated',
      'product.deleted',
      'inventory.updated',
      'offer.updated',
      'store.updated',
      'price_offer.updated',
    ]);
    for (final type in storefrontWebhookEventTypes) {
      final raw = fixture(type);
      expect(isStorefrontWebhookEvent(raw), isTrue, reason: type);
      expect(isStorefrontWebhookEvent(raw, type), isTrue, reason: type);
      final other = storefrontWebhookEventTypes.firstWhere((t) => t != type);
      expect(isStorefrontWebhookEvent(raw, other), isFalse, reason: type);

      final event = parseStorefrontWebhookEvent(
          Uint8List.fromList(utf8.encode(jsonEncode(raw))));
      expect(event.type, type);
      expect(event.sequence, raw['sequence']);
      expect(event.accountId, (raw['account'] as Map)['id']);
      switch (event) {
        case StorefrontProductUpdatedEvent(:final object):
          expect(['PUBLISHED', 'UNPUBLISHED'], contains(object.status));
        case StorefrontProductDeletedEvent(:final object):
          expect(object.status, 'DELETED');
        case StorefrontInventoryUpdatedEvent(:final object):
          // `id` is "<branchId>:<item id>", not a UUID.
          expect(object.id, '${object.branchId}:${object.variantId}');
        case StorefrontOfferUpdatedEvent(:final object):
          expect(object.id, isNotEmpty);
        case StorefrontStoreUpdatedEvent(:final object):
          expect(object.reload, ['inventory']);
        case StorefrontPriceOfferUpdatedEvent(:final object):
          expect(object.productId, isNotEmpty);
          expect(object.lastUnitPrice.currency, object.listUnitPrice.currency);
      }
    }
  });

  test('the webhook type check refuses what is not a storefront event', () {
    expect(isStorefrontWebhookEvent({'type': 'order.created'}), isFalse);
    expect(isStorefrontWebhookEvent(null), isFalse);
    expect(isStorefrontWebhookEvent('store.updated'), isFalse);
    expect(isStorefrontWebhookEvent(<String, dynamic>{}), isFalse);
    expect(isStorefrontWebhookEvent({'type': 7}), isFalse);
    expect(
        () => StorefrontWebhookEvent.fromJson({
              'type': 'order.created',
              'data': {'object': <String, dynamic>{}},
              'id': 'x',
              'apiVersion': 'x',
              'createdAt': 'x',
              'livemode': true,
              'account': {'id': 'a'},
              'sequence': 1,
            }),
        throwsFormatException);
  });
}
