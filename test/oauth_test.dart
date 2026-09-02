import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:waysdrop/oauth.dart';

void main() {
  late Map<String, dynamic> fixture;

  setUp(() {
    final raw = File('test/fixtures/oauth.json').readAsStringSync();
    fixture = jsonDecode(raw) as Map<String, dynamic>;
  });

  test('validateClientId accepts staging client id', () {
    expect(() => validateClientId(fixture['clientId'] as String), returnsNormally);
  });

  test('PKCE vector matches shared fixture', () {
    expect(
      generateCodeChallenge(fixture['code_verifier'] as String),
      fixture['code_challenge'],
    );
  });

  test('buildAuthorizeUrl includes PKCE params', () {
    final pair = generatePkcePair();
    final discovery = fixture['discovery'] as Map<String, dynamic>;
    final url = buildAuthorizeUrl(
      discovery['authorization_endpoint'] as String,
      fixture['clientId'] as String,
      fixture['redirectUri'] as String,
      scope: 'openid profile',
      state: 'xyz',
      pkce: pair,
    );
    expect(url, contains('client_id='));
    expect(url, contains('code_challenge='));
  });
}
