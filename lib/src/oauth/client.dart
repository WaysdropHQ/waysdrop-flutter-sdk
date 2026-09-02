import 'dart:convert';

import 'package:http/http.dart' as http;

import 'errors.dart';
import 'pkce.dart' as pkce;
import 'types.dart';

class OAuthClient {
  OAuthClient({
    required this.clientId,
    required this.redirectUri,
    this.clientSecret,
    String? issuer,
    this.httpClient,
    this.timeout = const Duration(seconds: 30),
  }) {
    validateClientId(clientId);
    this.issuer = (issuer ?? inferOAuthIssuer(clientId)).replaceAll(RegExp(r'/$'), '');
  }

  final String clientId;
  final String? clientSecret;
  final String redirectUri;
  late final String issuer;
  final http.Client? httpClient;
  final Duration timeout;

  DiscoveryDocument? _discovery;

  http.Client get _http => httpClient ?? http.Client();

  Future<DiscoveryDocument> getDiscovery() async {
    if (_discovery != null) return _discovery!;
    final res = await _http
        .get(Uri.parse('$issuer/oauth/.well-known/openid-configuration'))
        .timeout(timeout);
    if (res.statusCode >= 400) {
      throw OAuthError(res.statusCode, res.body);
    }
    _discovery = DiscoveryDocument.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    return _discovery!;
  }

  String buildAuthorizeUrl({String scope = 'openid profile email', String? state, PkcePair? pkcePair}) {
    return pkce.buildAuthorizeUrl(
      '$issuer/oauth/authorize',
      clientId,
      redirectUri,
      scope: scope,
      state: state,
      pkce: pkcePair,
    );
  }

  Future<TokenResponse> exchangeCode(String code, {String? codeVerifier}) async {
    final body = <String, String>{
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': redirectUri,
      'client_id': clientId,
    };
    if (clientSecret != null) body['client_secret'] = clientSecret!;
    if (codeVerifier != null) body['code_verifier'] = codeVerifier;
    return _tokenRequest(body);
  }

  Future<TokenResponse> refreshToken(String refreshToken) async {
    final body = <String, String>{
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': clientId,
    };
    if (clientSecret != null) body['client_secret'] = clientSecret!;
    return _tokenRequest(body);
  }

  Future<void> revokeToken(String token) async {
    final body = <String, String>{
      'token': token,
      'client_id': clientId,
    };
    if (clientSecret != null) body['client_secret'] = clientSecret!;
    await _request('POST', '/oauth/revoke', body: body);
  }

  Future<UserInfo> getUserInfo(String accessToken) async {
    final json = await _request(
      'GET',
      '/oauth/userinfo',
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    return UserInfo.fromJson(json);
  }

  Future<TokenResponse> _tokenRequest(Map<String, String> body) async {
    final json = await _request('POST', '/oauth/token', body: body);
    return TokenResponse.fromJson(json);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$issuer$path');
    final mergedHeaders = {'Accept': 'application/json', ...?headers};
    late http.Response res;
    if (method == 'GET') {
      res = await _http.get(uri, headers: mergedHeaders).timeout(timeout);
    } else {
      mergedHeaders['Content-Type'] = 'application/json';
      res = await _http
          .post(uri, headers: mergedHeaders, body: jsonEncode(body ?? {}))
          .timeout(timeout);
    }
    final decoded = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw OAuthError(
        res.statusCode,
        decoded['message']?.toString() ?? 'OAuth request failed',
        error: decoded['error'] as String?,
        errorDescription: decoded['error_description'] as String?,
      );
    }
    return decoded;
  }
}
