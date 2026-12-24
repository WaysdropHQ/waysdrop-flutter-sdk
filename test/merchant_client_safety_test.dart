@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:waysdrop/oauth.dart';
import 'package:waysdrop/src/safety.dart' show checkedBaseUrl;
import 'package:waysdrop/waysdrop.dart';

import 'support/stub_server.dart';

final apiKey = 'wsp_staging_${'a1' * 32}';
final clientId = 'wdo_staging_${'b' * 32}';

/// What no error may repeat.
const private = 'PRIVATE';

const limit = Duration(milliseconds: 200);

void main() {
  late Stub stub;

  setUp(() async => stub = await Stub.start());
  tearDown(() => stub.close());

  WaysdropClient merchant() =>
      WaysdropClient(apiKey: apiKey, baseUrl: stub.url, timeout: limit);
  OAuthClient oauth([String? secret = private]) => OAuthClient(
      clientId: clientId,
      clientSecret: secret,
      redirectUri: 'https://shop.example/callback',
      issuer: stub.url,
      timeout: limit);

  /// One call of each way out of the existing clients.
  Map<String, Future<Object?> Function()> calls() => {
        'partner': () => merchant().listFleetTypes(),
        'storefront': () =>
            merchant().storefront.shoppers.me('shop', shopperToken: 'a.b-c'),
        'oauth discovery': () => oauth().getDiscovery(),
        'oauth userinfo': () => oauth().getUserInfo('a.b-c'),
      };

  Matcher errorWithStatus(int status, String saying) => throwsA(allOf(
        anyOf(
          isA<WaysdropException>()
              .having((e) => e.statusCode, 'status', status),
          isA<OAuthError>().having((e) => e.statusCode, 'status', status),
        ),
        predicate((e) => '$e'.contains(saying), 'says $saying'),
        predicate((e) => !'$e'.contains(private), 'repeats nothing'),
      ));

  test('a redirect is not followed', () async {
    final other = await Stub.start();
    addTearDown(other.close);
    for (final status in [301, 302, 303, 307, 308]) {
      stub.handle = (_) => Answer(private,
          status: status, headers: {'location': '${other.url}/$private'});
      for (final call in calls().entries) {
        await expectLater(call.value(), errorWithStatus(status, 'redirect'),
            reason: '${call.key} $status');
      }
    }
    expect(other.seen, isEmpty);
  });

  test('an answer that is not JSON is our own error, without its text',
      () async {
    for (final (status, body) in [
      (502, '<html>$private</html>'),
      (200, '<html>$private</html>'),
      (500, 'null'),
      (503, '"$private"'),
    ]) {
      stub.handle = (_) => Answer(body, status: status);
      for (final call in calls().entries) {
        await expectLater(call.value(), errorWithStatus(status, 'not from'),
            reason: '${call.key} $status $body');
      }
    }
  });

  test('a proxy page keeps its Retry-After', () async {
    stub.handle = (_) =>
        const Answer('<html>', status: 503, headers: {'retry-after': '9'});
    await expectLater(
        merchant().listFleetTypes(),
        throwsA(isA<WaysdropException>()
            .having((e) => e.retryAfterSeconds, 'retryAfter', 9)));
  });

  test('every call has a time limit, for the whole answer', () async {
    for (final headers in [false, true]) {
      stub.handle = (_) => Silence(afterHeaders: headers);
      for (final call in calls().entries) {
        await expectLater(call.value(), throwsA(isA<TimeoutException>()),
            reason: '${call.key}, headers sent: $headers');
      }
    }
  });

  test('a token with a space or line break is refused before sending', () {
    final bad = [
      '$private key',
      '$private\n',
      'PRIV\r\nATE',
      '$private\u0000',
      '$private\u00e9',
      '$private\u2028',
    ];
    Matcher refused() => throwsA(isA<ArgumentError>()
        .having((e) => '$e', 'text', isNot(contains('PRIV'))));
    for (final token in bad) {
      expect(oauth().getUserInfo(token), refused());
      expect(merchant().storefront.shoppers.me('shop', shopperToken: token),
          refused());
      expect(() => oauth(token), refused());
      expect(
          () => WaysdropClient(apiKey: '$apiKey$token'), throwsArgumentError);
    }
    expect(stub.seen, isEmpty);
  });

  /// Every call that puts your text into a path.
  Map<String, Future<Object?> Function(String id)> byId() {
    final client = merchant();
    final shop = client.storefront;
    const token = 'tok';
    const key = 'k1';
    return {
      'cancelDeliveryRequest': (id) => client.cancelDeliveryRequest(id),
      'deletePackage': (id) => client.deletePackage(id),
      'getDelivery': (id) => client.getDelivery(id),
      'resendCollectionLink': (id) => client.resendCollectionLink(id),
      'getPaymentByExternalReference': (id) =>
          client.getPaymentByExternalReference(id),
      'getStore': (id) => shop.catalogue.getStore(id),
      'getProduct': (id) => shop.catalogue.getProduct('s', id),
      'stock.list': (id) => shop.stock.list('s', id),
      'orders.get': (id) => shop.orders.get('s', id, shopperToken: token),
      'returns.get': (id) => shop.returns.get('s', id, shopperToken: token),
      'priceOffers.get': (id) =>
          shop.priceOffers.get('s', id, shopperToken: token),
      'priceOffers.accept': (id) => shop.priceOffers
          .accept('s', id, shopperToken: token, idempotencyKey: key),
      'priceOffers.withdraw': (id) => shop.priceOffers
          .withdraw('s', id, shopperToken: token, idempotencyKey: key),
    };
  }

  test('an id cannot lead a call to another route', () async {
    stub.handle = (_) => const Answer('{}', status: 404);
    for (final call in byId().entries) {
      for (final bad in ['', '.', '..']) {
        // An error of the Future, so `catchError` sees it too.
        await expectLater(call.value(bad), throwsArgumentError,
            reason: '${call.key} "$bad"');
      }
    }
    expect(stub.seen, isEmpty);

    for (final call in byId().entries) {
      stub.seen.clear();
      await expectLater(
          call.value('../wallet?x=1'), throwsA(isA<WaysdropException>()));
      expect(stub.seen.single.uri.toString(), contains('..%2Fwallet%3Fx%3D1'),
          reason: call.key);
    }
  });

  test('a bad base address is an error when the client is made', () {
    for (final url in [
      '',
      'api.waysdrop.com',
      '/proxy',
      'htp://a.example',
      'https://',
      'http://[$private',
      'https://a.example:99999',
      'https://a.exa mple',
      'https://a.example?k=$private',
      'https://a.example#x',
    ]) {
      final refused = throwsA(isA<ArgumentError>()
          .having((e) => '$e', 'text', isNot(contains(private))));
      expect(() => WaysdropClient(apiKey: apiKey, baseUrl: url), refused,
          reason: url);
      expect(
          () => OAuthClient(
              clientId: clientId,
              redirectUri: 'https://shop.example/callback',
              issuer: url),
          refused,
          reason: url);
    }
    for (final url in [
      'http://localhost:3000/',
      'http://api.test/v1',
      'http://[::1]:8080',
    ]) {
      WaysdropClient(apiKey: apiKey, baseUrl: url).close();
    }
    // In a web page, a path is the page's own server.
    expect(checkedBaseUrl('/proxy/', 'baseUrl', web: true), '/proxy');
    expect(() => checkedBaseUrl('proxy', 'baseUrl', web: true),
        throwsArgumentError);
  });

  test('real tokens and a public app without a secret are accepted', () async {
    stub.handle = (_) => const Answer('{"sub":"u1"}');
    await oauth().getUserInfo('eyJhbGciOi.J9-_~+/=.sig');
    expect(stub.seen.single.headers['authorization'],
        'Bearer eyJhbGciOi.J9-_~+/=.sig');
    oauth(null);
    oauth('');
  });

  test('no key or secret when a client is printed or serialised', () {
    for (final client in [merchant(), merchant().storefront, oauth()]) {
      expect('$client', isNot(anyOf(contains(private), contains(apiKey))));
      expect(
          () => jsonEncode(client), throwsA(isA<JsonUnsupportedObjectError>()));
    }
  });
}
