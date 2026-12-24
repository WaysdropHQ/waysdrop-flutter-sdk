// Dart prints `Instance of 'Name'` unless a class says otherwise, so what can
// leak is a `toString` of ours or an error that repeats its input.

import 'package:test/test.dart';
import 'package:waysdrop/courier.dart';
import 'package:waysdrop/oauth.dart';
import 'package:waysdrop/waysdrop.dart';

const secret = 'do-not-print-7f3a';
final apiKey = 'wsp_staging_${'a' * 64}';
final clientId = 'wdo_staging_${'b' * 32}';
final header = 't=1700000000,v1=${'0' * 64}';

Matcher get refusedQuietly => throwsA(
    isA<ArgumentError>().having((e) => '$e', 'text', isNot(contains(secret))));

void main() {
  // A Set, a lazy list and a Map all print what they hold.
  final wrongKinds = <String, Object>{
    'a Set': {secret},
    'a lazy list': [secret].where((s) => s.isNotEmpty),
    'a Map': {'current': secret},
    'a list in the list': [
      [secret]
    ],
  };
  for (final MapEntry(key: kind, value: secrets) in wrongKinds.entries) {
    test('webhook secrets passed as $kind are refused without printing them',
        () {
      expect(() => verifyWebhookV2(const [], header, secrets), refusedQuietly);
      expect(() => constructWebhookEventV2(const [], header, secrets),
          refusedQuietly);
      expect(() => constructCourierEvent(const <int>[], header, secrets),
          refusedQuietly);
    });
  }

  final holders = <String, Object Function()>{
    'the shopper session': () => const StorefrontShopperSession(
        shopperToken: secret,
        expiresAt: '2026-12-10T10:30:00.000Z',
        canOrder: true),
    'the sign-in code': () => const StorefrontVerifyRequest(
        contact: StorefrontPhone('+2348000000000'),
        loginId: 'login-1',
        code: secret),
    'the OAuth tokens': () => TokenResponse(
        accessToken: secret,
        tokenType: 'Bearer',
        expiresIn: 3600,
        refreshToken: secret,
        scope: 'openid'),
    'the PKCE verifier': () =>
        PkcePair(codeVerifier: secret, codeChallenge: 'challenge'),
    'the OAuth client': () => OAuthClient(
        clientId: clientId,
        redirectUri: 'https://shop.example/callback',
        clientSecret: secret),
    'the merchant client': () => WaysdropClient(apiKey: apiKey),
    'the courier client': () =>
        CourierClient(apiKey: 'wsc_test_$secret'.replaceAll('-', '_')),
    'the pickup code': () => PickupCode.fromJson(const {
          'stopId': 'stop-1',
          'riderId': 'rider-1',
          'code': secret,
          'qrText': secret,
          'expiresAt': '2026-12-10T10:30:00.000Z',
          'confirmBy': 'SCAN',
          'linkSent': false,
        }),
    'the receiver\'s code': () => const CompleteStopRequest(
        riderId: 'rider-1',
        location: RiderLocation(lat: 6.5, lon: 3.4),
        code: secret),
    'the practice code': () => PracticeHelp.fromJson(const {
          'dropoffCode': secret,
          'wrongCode': secret,
          'standHere': {'lat': 6.5, 'lon': 3.4},
          'standTooFar': {'lat': 6.6, 'lon': 3.4},
        }),
  };
  for (final MapEntry(key: name, value: build) in holders.entries) {
    test('$name is not printed', () {
      expect(
          '${build()}',
          isNot(anyOf(contains(secret), contains(secret.replaceAll('-', '_')),
              contains(apiKey))));
    });
  }
}
