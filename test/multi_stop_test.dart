import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

final apiKey = 'wsp_staging_${'a' * 64}';
const base = 'https://staging-api.waysdrop.com';
const quoteId = '0193b2f4-0000-7000-8000-00000000q001';

Map<String, dynamic> money(String minor) =>
    {'amountMinor': minor, 'currency': 'NGN'};

/// A client whose HTTP answers [status] + [payload] and records each request.
class Stub {
  Stub(this.status, this.payload, {this.headers = const {}});

  final int status;
  final Object payload;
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

  Map<String, dynamic> get body =>
      jsonDecode(requests.single.body) as Map<String, dynamic>;
}

Map<String, dynamic> ok(Object data, [String message = 'OK']) =>
    {'success': true, 'message': message, 'data': data};

/// The `/api/*` error body (legacy envelope, machine code in `details.code`).
Map<String, dynamic> apiError(
        int status, String message, Map<String, dynamic> details) =>
    {
      'statusCode': status,
      'correlationId': 'corr-1',
      'method': 'POST',
      'timestamp': '2026-12-10T10:00:00.000Z',
      'path': '/api/deliveries',
      'url': '$base/api/deliveries',
      'message': message,
      'details': details,
      'health': '$base/health/status',
    };

const stops = DeliveryStopsRequest(
  pickups: [
    PickupInput(
      ref: 'shop',
      address: StopAddressInput(address: '12 Allen Avenue, Ikeja, Lagos'),
      packages: [
        PickupPackageInput(
            ref: 'p1', packageId: '0193b2f4-0000-7000-8000-0000000000a1'),
        PickupPackageInput(
            ref: 'p2', packageId: '0193b2f4-0000-7000-8000-0000000000a2'),
      ],
    ),
  ],
  dropoffs: [
    DropoffInput(
      address: StopAddressInput(address: '45 Admiralty Way, Lekki, Lagos'),
      recipient: RecipientContact(name: 'Ada Obi', phone: '+2348000000000'),
      packageRefs: ['p1'],
    ),
    DropoffInput(
      address: StopAddressInput(address: '7 Awolowo Road, Ikoyi, Lagos'),
      recipient: RecipientContact(name: 'Tunde Bello', phone: '+2348000000001'),
      packageRefs: ['p2'],
      payOnDelivery: DropoffPayOnDeliveryInput(
        amount: MoneyInput(amountMinor: '1500000', currency: 'NGN'),
      ),
    ),
  ],
);

Map<String, dynamic> stopsJson() => {
      'pickups': [
        {
          'ref': 'shop',
          'address': {'address': '12 Allen Avenue, Ikeja, Lagos'},
          'packages': [
            {'ref': 'p1', 'packageId': '0193b2f4-0000-7000-8000-0000000000a1'},
            {'ref': 'p2', 'packageId': '0193b2f4-0000-7000-8000-0000000000a2'},
          ],
        },
      ],
      'dropoffs': [
        {
          'address': {'address': '45 Admiralty Way, Lekki, Lagos'},
          'recipient': {'name': 'Ada Obi', 'phone': '+2348000000000'},
          'packageRefs': ['p1'],
        },
        {
          'address': {'address': '7 Awolowo Road, Ikoyi, Lagos'},
          'recipient': {'name': 'Tunde Bello', 'phone': '+2348000000001'},
          'packageRefs': ['p2'],
          'payOnDelivery': {'amount': money('1500000')},
        },
      ],
    };

Map<String, dynamic> quoteJson() => {
      'quoteId': quoteId,
      'expiresAt': '2026-12-10T10:15:00.000Z',
      'currency': 'NGN',
      'routeType': 'INTER_CITY',
      'fleetTypeId': null,
      'urgency': null,
      'slot': null,
      'plan': {
        'version': 1,
        'algorithm': 'insertion+2opt',
        'stops': [
          {
            'ref': 'p0',
            'position': 0,
            'kind': 'PICKUP',
            'status': 'PENDING',
            'inputRef': 'shop',
            'address': {
              'addressLine1': '12 Allen Avenue',
              'lat': 6.6018,
              'lng': 3.3515
            },
            'serviceS': 300,
            'packageIds': ['0193b2f4-0000-7000-8000-0000000000a1'],
          },
          {
            'ref': 'd1',
            'position': 1,
            'kind': 'DROPOFF',
            'status': 'PENDING',
            'pickupRefs': ['p0'],
            'address': {
              'addressLine1': '7 Awolowo Road',
              'lat': 6.45,
              'lng': 3.43
            },
            'serviceS': 180,
            'feeShare': money('312500'),
            'packageIds': ['0193b2f4-0000-7000-8000-0000000000a2'],
          },
          {
            'ref': 'd0',
            'position': 2,
            'kind': 'DROPOFF',
            'status': 'PENDING',
            'pickupRefs': ['p0'],
            'address': {
              'addressLine1': '45 Admiralty Way',
              'lat': 6.44,
              'lng': 3.47
            },
            'serviceS': 180,
            'feeShare': money('437500'),
            'packageIds': ['0193b2f4-0000-7000-8000-0000000000a1'],
          },
        ],
        'legs': [
          {
            'seq': 0,
            'fromRef': 'p0',
            'toRef': 'd1',
            'distanceM': 21000,
            'durationS': 2400,
            'source': 'google'
          },
          {
            'seq': 1,
            'fromRef': 'd1',
            'toRef': 'd0',
            'distanceM': 6000,
            'durationS': 900,
            'source': 'google'
          },
        ],
        'totalDistanceM': 27000,
        'etaS': 3780,
        'degraded': false,
        'optimizedSavingsM': 4200,
      },
      'priceLines': [
        {'code': 'DISTANCE', 'label': 'Distance', 'amount': money('650000')},
        {
          'code': 'EXTRA_STOPS',
          'label': 'Extra stops',
          'amount': money('100000')
        },
      ],
      'total': money('750000'),
      'perStopShare': [
        {'ref': 'd0', 'amount': money('437500')},
        {'ref': 'd1', 'amount': money('312500')},
      ],
      'courier': {'matching': 'ANYONE', 'courierProfileIds': <String>[]},
      'feePayer': {
        'payer': 'CREATOR',
        'creatorDue': money('750000'),
        'recipientDue': money('0')
      },
    };

Map<String, dynamic> stopJson(int sequence, String kind, String status,
        {String? failedReason}) =>
    {
      'object': 'delivery_stop',
      'id': '0193b2f4-0000-7000-8000-00000000500$sequence',
      'deliveryId': '0193b2f4-0000-7000-8000-00000000d001',
      'trackingId': 'P2P-7Q2K9X',
      'sequence': sequence,
      'kind': kind,
      'status': status,
      'address': {
        'id': '0193b2f4-0000-7000-8000-00000000a00$sequence',
        'label': null,
        'addressLine1': 'Somewhere',
        'addressLine2': null,
        'floor': null,
        'state': 'Lagos',
        'region': 'Lagos',
        'country': 'Nigeria',
        'countryCode': 'NG',
        'zipCode': null,
        'lat': 6.5,
        'lon': 3.4,
        'contactName': null,
        'contactPhone': null,
        'contactEmail': null,
        'note': null,
      },
      'arrivedAt': null,
      'completedAt': null,
      'failedReason': failedReason,
    };

Map<String, dynamic> v2Delivery(
        {String status = 'DELIVERED', String? outcome = 'SOME'}) =>
    {
      'id': '0193b2f4-0000-7000-8000-00000000d001',
      'trackingId': 'P2P-7Q2K9X',
      'status': status,
      'type': 'P2P',
      'engine': 'V2',
      'stops': [
        stopJson(0, 'PICKUP', 'COMPLETED'),
        stopJson(2, 'DROPOFF', 'COMPLETED'),
        stopJson(1, 'DROPOFF', 'FAILED', failedReason: 'RECIPIENT_UNREACHABLE'),
        stopJson(3, 'RETURN', 'COMPLETED'),
      ],
      'planVersion': 1,
      'outcome': outcome,
      'proofs': <Object>[],
      'deliverySteps': <Object>[],
    };

Map<String, dynamic> createdWallet() => {
      'engine': 'V2',
      'delivery': v2Delivery(status: 'ASSIGNING', outcome: null),
      'payment': {
        'status': 'PAID',
        'reference': 'PAYMENT-abc',
        'debits': [
          {
            'amount': money('750000'),
            'covers': money('750000'),
            'fx': {
              'rateUsdToLocal': '1500',
              'source': 'OPEN_EXCHANGE',
              'capturedAt': '2026-12-10T10:00:00.000Z'
            },
          },
        ],
        'payer': 'CREATOR',
        'due': money('750000'),
        'walletChannel': 'MERCHANT',
      },
      'recipient': null,
    };

const walletBody = CreateMultiStopDelivery(
  source: CreateFromQuote(quoteId),
  payment: WalletPayment(),
);

void main() {
  group('quote', () {
    test('posts the stops as sent, with no currency or idempotency key',
        () async {
      final stub = Stub(200, ok(quoteJson(), 'Delivery quoted successfully'));
      final quote = await stub
          .client(displayCurrency: 'USD')
          .quoteMultiStopDelivery(stops);

      expect(stub.requests, hasLength(1));
      final request = stub.requests.single;
      expect(request.url.toString(), '$base/api/deliveries/quote');
      expect(request.method, 'POST');
      expect(stub.body, stopsJson());
      expect(request.headers.containsKey('Idempotency-Key'), isFalse);
      expect(request.headers['api-key'], apiKey);
      expect(quote.quoteId, quoteId);
      expect(quote.plan.stops[1].kind, DeliveryStopKind.dropoff);
      expect(quote.plan.stops[0].inputRef, 'shop');
      // Money stays integer minor units; the shares add up to the total exactly.
      final shares = quote.perStopShare
          .map((s) => parseMinorUnits(s.amount))
          .fold(BigInt.zero, (a, b) => a + b);
      expect(shares, parseMinorUnits(quote.total));
      expect(parseMinorUnits(quote.total), BigInt.from(750000));
    });
  });

  group('create', () {
    test('from a quote sends the key, the body as sent and the currency',
        () async {
      final stub = Stub(201, ok(createdWallet()));
      final out = await stub.client().createMultiStopDelivery(
            const CreateMultiStopDelivery(
              source: CreateFromQuote(quoteId),
              payment: WalletPayment(walletCurrency: 'NGN'),
              externalReference: 'order-48291',
              requireDeliveryProofCode: true,
            ),
            idempotencyKey: 'order-48291:attempt',
            currency: 'NGN',
          );

      final request = stub.requests.single;
      expect(request.url.toString(), '$base/api/deliveries?currency=NGN');
      expect(request.method, 'POST');
      expect(request.headers['Idempotency-Key'], 'order-48291:attempt');
      expect(request.headers['api-key'], apiKey);
      expect(request.headers['Content-Type'], contains('application/json'));
      expect(stub.body, {
        'quoteId': quoteId,
        'payment': {'method': 'WALLET', 'walletCurrency': 'NGN'},
        'externalReference': 'order-48291',
        'requireDeliveryProofCode': true,
      });

      expect(out.engine, DeliveryEngine.v2);
      final payment = out.payment! as MultiStopPaymentPaid;
      expect(payment.walletChannel, WalletChannel.merchant);
      expect(parseMinorUnits(payment.debits![0].amount), BigInt.from(750000));
      expect(out.delivery.stops, hasLength(4));
    });

    test(
        'from stops with CHECKOUT returns the hosted link and the recipient part',
        () async {
      final created = {
        'engine': 'V2',
        'delivery': v2Delivery(),
        'payment': {
          'status': 'PENDING',
          'checkoutUrl': 'https://checkout.example/pay/abc',
          'reference': 'PAYMENT-def',
          'hostedCheckout': {
            'reference': 'PAYMENT-def',
            'processor': 'PAYSTACK',
            'charge_amount': 3750,
            'charge_currency': 'NGN',
          },
          'payer': 'SPLIT',
          'due': money('375000'),
        },
        'recipient': {
          'status': 'PENDING',
          'amount': money('375000'),
          'checkoutUrl': null
        },
      };
      final stub = Stub(201, ok(created));
      final out = await stub.client().createMultiStopDelivery(
            CreateMultiStopDelivery(
              source: CreateFromStops(DeliveryStopsRequest(
                pickups: stops.pickups,
                dropoffs: [stops.dropoffs[0]],
                feePayer: FeePayer.split,
                timing: const TimingScheduled(DeliverySlotInput(
                    date: '2026-12-11', window: '09:00 - 12:00')),
                timeZone: 'Africa/Lagos',
                courier: const CourierSpecific(
                    '0193b2f4-0000-7000-8000-0000000000c1'),
              )),
              payment: const CheckoutPayment(
                  callbackUrl: 'https://shop.example/checkout/complete'),
            ),
            idempotencyKey: '8f1c2d3e-0000-4000-8000-000000000001',
          );

      expect(stub.requests.single.url.toString(), '$base/api/deliveries');
      final expected = stopsJson();
      (expected['dropoffs'] as List<dynamic>).removeLast();
      expected.addAll({
        'feePayer': 'SPLIT',
        'urgency': 'SCHEDULED',
        'slot': {'date': '2026-12-11', 'window': '09:00 - 12:00'},
        'timeZone': 'Africa/Lagos',
        'courier': {
          'mode': 'SPECIFIC',
          'courierProfileId': '0193b2f4-0000-7000-8000-0000000000c1'
        },
        'payment': {'method': 'CHECKOUT'},
        'callbackUrl': 'https://shop.example/checkout/complete',
      });
      expect(stub.body, expected);

      final payment = out.payment! as MultiStopPaymentPending;
      expect(payment.checkoutUrl, 'https://checkout.example/pay/abc');
      expect(out.recipient!.status, RecipientPaymentStatus.pending);
      expect(out.recipient!.checkoutUrl, isNull);
      expect(
        parseMinorUnits(out.recipient!.amount) + parseMinorUnits(payment.due!),
        BigInt.from(750000),
      );
    });

    test('an existing externalReference gives null payment and recipient',
        () async {
      final stub = Stub(
          201,
          ok({
            'engine': 'V2',
            'delivery': v2Delivery(),
            'payment': null,
            'recipient': null,
          }));
      final out = await stub
          .client()
          .createMultiStopDelivery(walletBody, idempotencyKey: 'k-2');
      expect(out.payment, isNull);
      expect(out.recipient, isNull);
    });

    for (final bad in ['', 'has space', 'x' * 256, 'emoji-✓']) {
      test(
          'refuses idempotency key "${bad.length > 20 ? 'x*256' : bad}" before any request',
          () async {
        final stub = Stub(201, ok({}));
        await expectLater(
          stub
              .client()
              .createMultiStopDelivery(walletBody, idempotencyKey: bad),
          throwsArgumentError,
        );
        expect(stub.requests, isEmpty);
      });
    }
  });

  group('createDeliveryRequest', () {
    const body = {'origin': 'Ikeja, Lagos', 'destination': 'Lekki, Lagos'};
    final created =
        ok({'id': 'p2p-1', 'status': 'PENDING', 'deliveryId': 'd-1'});

    test('sends its optional idempotency key', () async {
      final stub = Stub(201, created);
      final out = await stub.client().createDeliveryRequest(body,
          currency: 'NGN', idempotencyKey: 'order-48291');
      final request = stub.requests.single;
      expect(request.url.toString(), '$base/api/request?currency=NGN');
      expect(request.headers['Idempotency-Key'], 'order-48291');
      expect(stub.body, {...body, 'currency': 'NGN'});
      expect(out.deliveryId, 'd-1');
    });

    test('sends no key when none is given', () async {
      final stub = Stub(201, created);
      await stub.client().createDeliveryRequest(body);
      expect(
          stub.requests.single.headers.containsKey('Idempotency-Key'), isFalse);
    });

    test('refuses a bad key before any request', () async {
      for (final bad in ['', 'has space', 'x' * 256, 'emoji-✓']) {
        final stub = Stub(201, created);
        await expectLater(
          stub.client().createDeliveryRequest(body, idempotencyKey: bad),
          throwsArgumentError,
        );
        expect(stub.requests, isEmpty);
      }
    });
  });

  group('errors', () {
    test('422 RECIPIENT_PHONE_REQUIRED is typed and names the drop-off',
        () async {
      final stub = Stub(
        422,
        apiError(
            422,
            "Add the recipient's phone number. They need it to get the delivery code.",
            {
              'code': 'RECIPIENT_PHONE_REQUIRED',
              'field': 'dropoffs[2].recipient.phone',
              'reason': 'DROP_CODE_UNREACHABLE',
            }),
      );
      await expectLater(
        stub
            .client()
            .createMultiStopDelivery(walletBody, idempotencyKey: 'k-3'),
        throwsA(
          isA<RecipientPhoneRequiredException>()
              .having(
                  (e) => e, 'is a WaysdropException', isA<WaysdropException>())
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.code, 'code', 'RECIPIENT_PHONE_REQUIRED')
              .having((e) => e.field, 'field', 'dropoffs[2].recipient.phone')
              .having((e) => e.reason, 'reason', dropCodeUnreachable)
              .having((e) => e.dropoffIndex, 'dropoffIndex', 2)
              .having((e) => isWaysdropException(e, 'RECIPIENT_PHONE_REQUIRED'),
                  'isWaysdropException', isTrue),
        ),
      );
    });

    test('RECIPIENT_PHONE_REQUIRED from the quote route has no drop-off index',
        () async {
      final stub = Stub(422,
          apiError(422, 'Add the phone', {'code': 'RECIPIENT_PHONE_REQUIRED'}));
      await expectLater(
        stub.client().quoteMultiStopDelivery(stops),
        throwsA(isA<RecipientPhoneRequiredException>()
            .having((e) => e.field, 'field', 'dropoffs.recipient.phone')
            .having((e) => e.dropoffIndex, 'dropoffIndex', isNull)),
      );
    });

    test('400 STOPS_INVALID_INPUT exposes field and reason', () async {
      final stub = Stub(
        400,
        apiError(
            400,
            'One delivery has one vehicle, one pickup time and one courier choice.',
            {
              'code': 'STOPS_INVALID_INPUT',
              'field': 'dropoffs',
              'reason': 'COURIERS_DIFFER',
            }),
      );
      await expectLater(
        stub.client().quoteMultiStopDelivery(stops),
        throwsA(isA<WaysdropException>()
            .having((e) => e is RecipientPhoneRequiredException, 'is typed',
                isFalse)
            .having((e) => e.code, 'code', 'STOPS_INVALID_INPUT')
            .having((e) => e.field, 'field', 'dropoffs')
            .having((e) => e.reason, 'reason', 'COURIERS_DIFFER')
            .having((e) => isWaysdropException(e, 'QUOTE_EXPIRED'),
                'other code', isFalse)),
      );
    });

    test('409 IDEMPOTENCY_REQUEST_IN_PROGRESS carries Retry-After', () async {
      final stub = Stub(
        409,
        apiError(
            409,
            'This request is still being processed. Try again in a moment.',
            {'code': 'IDEMPOTENCY_REQUEST_IN_PROGRESS'}),
        headers: {'Retry-After': '2'},
      );
      await expectLater(
        stub
            .client()
            .createMultiStopDelivery(walletBody, idempotencyKey: 'k-4'),
        throwsA(isA<WaysdropException>()
            .having((e) => e.code, 'code', 'IDEMPOTENCY_REQUEST_IN_PROGRESS')
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 2)),
      );
    });

    test('an HTTP-date Retry-After is ignored', () async {
      final stub = Stub(429, apiError(429, 'slow down', {}),
          headers: {'Retry-After': 'Wed, 21 Oct 2026 07:28:00 GMT'});
      await expectLater(
        stub.client().quoteMultiStopDelivery(stops),
        throwsA(isA<WaysdropException>()
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', isNull)),
      );
    });

    test('the code table has 34 entries', () {
      expect(multiStopErrorStatus, hasLength(34));
    });

    for (final entry in multiStopErrorStatus.entries) {
      test('${entry.value} ${entry.key} surfaces as WaysdropException.code',
          () async {
        final details = entry.key == 'API_KEY_SCOPE_REQUIRED'
            ? {'code': entry.key, 'scope': 'wallet:spend'}
            : {'code': entry.key};
        final stub =
            Stub(entry.value, apiError(entry.value, 'refused', details));
        await expectLater(
          stub
              .client()
              .createMultiStopDelivery(walletBody, idempotencyKey: 'k-5'),
          throwsA(isA<WaysdropException>()
              .having((e) => e.statusCode, 'statusCode', entry.value)
              .having((e) => e.code, 'code', entry.key)
              .having(
                  (e) => isWaysdropException(e, entry.key), 'matches', isTrue)
              .having(
                  (e) => e.details!['scope'],
                  'scope',
                  entry.key == 'API_KEY_SCOPE_REQUIRED'
                      ? 'wallet:spend'
                      : isNull)),
        );
      });
    }

    test('an unknown future code still surfaces, with its status', () async {
      final stub =
          Stub(422, apiError(422, 'new rule', {'code': 'SOMETHING_NEW'}));
      await expectLater(
        stub.client().quoteMultiStopDelivery(stops),
        throwsA(isA<WaysdropException>()
            .having((e) => e.code, 'code', 'SOMETHING_NEW')
            .having((e) => e.statusCode, 'statusCode', 422)),
      );
    });
  });

  group('reads', () {
    test(
        "getDelivery returns a V2 delivery's stops in visiting order, planVersion and outcome",
        () async {
      final stub = Stub(200, ok(v2Delivery()));
      final d = await stub
          .client()
          .getDelivery('0193b2f4-0000-7000-8000-00000000d001');
      expect(stub.requests.single.url.toString(),
          '$base/api/deliveries/0193b2f4-0000-7000-8000-00000000d001');
      expect(d.engine, DeliveryEngine.v2);
      expect(d.isV2, isTrue);
      expect(d.stops!.map((s) => s.sequence), [0, 2, 1, 3]);
      expect(d.stops![2].failedReason,
          DeliveryStopFailedReason.recipientUnreachable);
      expect(d.stops![0].address!.lon, 3.4);
      expect(d.outcome, DropOutcome.some);
      expect(d.planVersion, 1);
    });

    test('getDelivery percent-encodes the id', () async {
      final stub = Stub(
          200,
          ok({
            'id': 'x',
            'trackingId': 't',
            'status': 'DELIVERED',
            'engine': 'LEGACY'
          }));
      await stub.client().getDelivery('a/b?c');
      expect(stub.requests.single.url.path, '/api/deliveries/a%2Fb%3Fc');
    });

    test('getDelivery of a legacy delivery has no stops', () async {
      final stub = Stub(
          200,
          ok({
            'id': 'd-legacy',
            'trackingId': 'P2P-OLD',
            'status': 'DELIVERED',
            'engine': 'LEGACY'
          }));
      final d = await stub.client().getDelivery('d-legacy');
      expect(d.engine, DeliveryEngine.legacy);
      expect(d.isV2, isFalse);
      expect(d.stops, isNull);
    });

    test('listDeliveries items carry engine and stopCount', () async {
      final page = {
        'data': [
          {
            'id': 'd1',
            'trackingId': 'P2P-1',
            'status': 'IN_TRANSIT',
            'type': 'P2P',
            'createdAt': '2026-12-10T10:00:00.000Z',
            'deliveryFee': '5.00',
            'deliveryFeeDisplay': {'usd': 5},
            'p2pDelivery': null,
            'engine': 'V2',
            'stopCount': 4
          },
          {
            'id': 'd2',
            'trackingId': 'P2P-2',
            'status': 'DELIVERED',
            'type': 'P2P',
            'createdAt': '2026-12-09T10:00:00.000Z',
            'deliveryFee': '3.00',
            'deliveryFeeDisplay': {'usd': 3},
            'p2pDelivery': null,
            'engine': 'LEGACY',
            'stopCount': 2
          },
        ],
        'meta': {'total': 2, 'page': 1, 'limit': 20, 'totalPages': 1},
      };
      final stub = Stub(200, ok(page));
      final out = await stub
          .client()
          .listDeliveries(params: {'status': 'IN_TRANSIT', 'limit': '20'});
      final query = stub.requests.single.url.queryParameters;
      expect(stub.requests.single.url.path, '/api/deliveries');
      expect(query['status'], 'IN_TRANSIT');
      expect(query['limit'], '20');
      expect(out.data.map((d) => [d.engine, d.stopCount]), [
        [DeliveryEngine.v2, 4],
        [DeliveryEngine.legacy, 2],
      ]);
    });
  });

  group('money', () {
    test('minorUnits builds pay-on-delivery money without floats', () {
      final built = minorUnits(BigInt.from(1500000), 'NGN');
      expect([built.amountMinor, built.currency], ['1500000', 'NGN']);
      expect(minorUnits(BigInt.zero, 'GHS').amountMinor, '0');
      expect(minorUnits(BigInt.parse('999999999999999999'), 'NGN').amountMinor,
          '999999999999999999');
      expect(() => minorUnits(BigInt.from(-1), 'NGN'), throwsArgumentError);
      expect(() => minorUnits(BigInt.from(10).pow(18), 'NGN'),
          throwsArgumentError);
      expect(() => minorUnits(BigInt.one, 'ngn'), throwsArgumentError);
    });

    test('parseMinorUnits reads wire money exactly and refuses non-integers',
        () {
      MoneyWire wire(String minor) =>
          MoneyWire(amountMinor: minor, currency: 'NGN');
      expect(parseMinorUnits(wire('9007199254740993')),
          BigInt.parse('9007199254740993'));
      expect(parseMinorUnits(wire('-250')), BigInt.from(-250));
      for (final bad in ['1.5', '01', '', '-']) {
        expect(() => parseMinorUnits(wire(bad)), throwsArgumentError,
            reason: bad);
      }
    });
  });

  group('type-level', () {
    test('the sealed request types accept exactly the legal shapes', () {
      CreateSource source = const CreateFromQuote(quoteId);
      MultiStopPaymentInput payment = const CheckoutPayment();
      DeliveryTiming timing = const TimingStandard();
      CourierChoice courier = const CourierSaved();
      // An exhaustive switch compiles only while every case is handled.
      String describe(CourierChoice c) => switch (c) {
            CourierAnyone() => 'anyone',
            CourierSaved() => 'saved',
            CourierCompany() => 'company',
            CourierSpecific() => 'specific',
          };
      expect(describe(courier), 'saved');
      expect(source.toJson(), {'quoteId': quoteId});
      expect(payment.toJson(), {
        'payment': {'method': 'CHECKOUT'}
      });
      expect(timing.toJson(), {'urgency': 'STANDARD'});
      expect(const TimingDefault().toJson(), isEmpty);
      expect(const TimingPriority().toJson(), {'urgency': 'PRIORITY'});
      expect(const CourierAnyone().toJson(), {'mode': 'ANYONE'});
      expect(const CourierSaved(courierProfileIds: ['a']).toJson(), {
        'mode': 'SAVED',
        'courierProfileIds': ['a']
      });
      expect(const CourierCompany('c').toJson(),
          {'mode': 'COMPANY', 'companyProfileId': 'c'});
    });
  });
}
