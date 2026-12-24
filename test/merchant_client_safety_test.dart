@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';

import 'package:test/test.dart';
import 'package:waysdrop/oauth.dart';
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
