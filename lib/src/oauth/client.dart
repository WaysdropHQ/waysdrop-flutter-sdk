import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'errors.dart';
import 'pkce.dart' as pkce;
import 'types.dart';

/// What can go into a header: visible ASCII. All that Waysdrop issues is.
final _headerToken = RegExp(r'^[\x21-\x7e]+$');

/// It never repeats the value.
ArgumentError _badSecret(String name) => ArgumentError(
    '$name is empty, or has a space, line break or other character that can\'t '
    'be in it. It was not sent.');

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
    // Empty or left out: a public app, which has no secret.
    final secret = clientSecret;
    if (secret != null && secret.isNotEmpty && !_headerToken.hasMatch(secret)) {
      throw _badSecret('clientSecret');
    }
    this.issuer =
        (issuer ?? inferOAuthIssuer(clientId)).replaceAll(RegExp(r'/$'), '');
  }

  final String clientId;
  final String? clientSecret;
  final String redirectUri;
  late final String issuer;
  final http.Client? httpClient;
  final Duration timeout;

  DiscoveryDocument? _discovery;

  Future<DiscoveryDocument> getDiscovery() async {
    if (_discovery != null) return _discovery!;
    final json =
        await _request('GET', '/oauth/.well-known/openid-configuration');
    _discovery = DiscoveryDocument.fromJson(json);
    return _discovery!;
  }

  String buildAuthorizeUrl(
      {String scope = 'openid profile email',
      String? state,
      PkcePair? pkcePair}) {
    return pkce.buildAuthorizeUrl(
      '$issuer/oauth/authorize',
      clientId,
      redirectUri,
      scope: scope,
      state: state,
      pkce: pkcePair,
    );
  }

  Future<TokenResponse> exchangeCode(String code,
      {String? codeVerifier}) async {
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
    // `dart:io` would repeat a token it can't send in the text of its error.
    if (!_headerToken.hasMatch(accessToken)) throw _badSecret('accessToken');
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
    final mergedHeaders = {'Accept': 'application/json', ...?headers};
    if (method != 'GET') mergedHeaders['Content-Type'] = 'application/json';
    final res = await _send(method, Uri.parse('$issuer$path'),
        headers: mergedHeaders,
        body: method == 'GET' ? null : jsonEncode(body ?? {}));
    final decoded = _answer(res);
    if (res.statusCode >= 400) {
      String? text(String key) => switch (decoded[key]) {
            final String value => value,
            _ => null,
          };
      throw OAuthError(
        res.statusCode,
        decoded['message']?.toString() ?? 'OAuth request failed',
        error: text('error'),
        errorDescription: text('error_description'),
      );
    }
    return decoded;
  }

  /// One exchange. It never follows a redirect, which would carry the secret or
  /// token to another address, and [timeout] covers the whole answer.
  Future<http.Response> _send(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    String? body,
  }) async {
    final client = httpClient ?? http.Client();
    final abort = Completer<void>();
    final request =
        http.AbortableRequest(method, uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers.addAll(headers ?? const {});
    if (body != null) request.body = body;
    try {
      return await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout, onTimeout: () {
        abort.complete();
        throw TimeoutException('No answer from Waysdrop', timeout);
      });
    } finally {
      // A client made for this one call is closed with it.
      if (httpClient == null) client.close();
    }
  }

  /// The answer as a JSON object. A redirect, or a text that is not one (a
  /// proxy's HTML page), is an [OAuthError] that repeats neither the text nor
  /// the address: we don't know who wrote them.
  Map<String, dynamic> _answer(http.Response res) {
    final status = res.statusCode;
    if (status >= 300 && status < 400) {
      throw OAuthError(
          status,
          'The answer is a redirect (status $status). It is not followed, '
          'because your credentials would go along.');
    }
    try {
      if (res.body.isEmpty) return {};
      if (jsonDecode(res.body) case final Map<String, dynamic> json) {
        return json;
      }
    } on FormatException {
      // Thrown below.
    }
    throw OAuthError(
        status, 'The answer (status $status) is not from Waysdrop.');
  }
}
