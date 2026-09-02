import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'types.dart';

String generateCodeVerifier([int length = 64]) {
  const chars =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~';
  final rand = Random.secure();
  return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
}

String generateCodeChallenge(String codeVerifier, {String method = 'S256'}) {
  if (method == 'plain') return codeVerifier;
  final digest = sha256.convert(utf8.encode(codeVerifier)).bytes;
  return base64Url.encode(digest).replaceAll('=', '');
}

PkcePair generatePkcePair() {
  final verifier = generateCodeVerifier();
  return PkcePair(
    codeVerifier: verifier,
    codeChallenge: generateCodeChallenge(verifier),
  );
}

String buildAuthorizeUrl(
  String authorizationEndpoint,
  String clientId,
  String redirectUri, {
  String scope = 'openid profile email',
  String? state,
  PkcePair? pkce,
}) {
  final uri = Uri.parse(authorizationEndpoint);
  final params = <String, String>{
    'client_id': clientId,
    'redirect_uri': redirectUri,
    'response_type': 'code',
    'scope': scope,
  };
  if (state != null) params['state'] = state;
  if (pkce != null) {
    params['code_challenge'] = pkce.codeChallenge;
    params['code_challenge_method'] = pkce.codeChallengeMethod;
  }
  return uri.replace(queryParameters: params).toString();
}
