class OAuthError implements Exception {
  OAuthError(this.statusCode, this.message,
      {this.error, this.errorDescription});

  final int statusCode;
  final String message;
  final String? error;
  final String? errorDescription;

  @override
  String toString() => errorDescription ?? message;
}

final _clientIdPattern = RegExp(r'^wdo_(live|staging)_[a-f0-9]{32}$');

String inferOAuthIssuer(String clientId) {
  if (clientId.startsWith('wdo_staging_')) {
    return 'https://staging-api.waysdrop.com';
  }
  if (clientId.startsWith('wdo_live_')) {
    return 'https://api.waysdrop.com';
  }
  return 'https://staging-api.waysdrop.com';
}

void validateClientId(String clientId) {
  if (!_clientIdPattern.hasMatch(clientId)) {
    throw ArgumentError(
      'Invalid OAuth client ID format. Expected wdo_live_… or wdo_staging_… with 32 hex chars.',
    );
  }
}
