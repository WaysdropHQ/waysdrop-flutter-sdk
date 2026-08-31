class WaysdropException implements Exception {
  WaysdropException(
    this.message, {
    required this.statusCode,
    this.details,
    this.quota,
    this.path,
  });

  final String message;
  final int statusCode;
  final Map<String, dynamic>? details;
  final Map<String, dynamic>? quota;
  final String? path;

  @override
  String toString() => 'WaysdropException: $message (status $statusCode)';
}

final _apiKeyPattern = RegExp(r'^wsp_(live|staging)_[a-f0-9]{64}$');

void validateApiKey(String apiKey) {
  if (!_apiKeyPattern.hasMatch(apiKey)) {
    throw ArgumentError(
      'Invalid API key format. Expected wsp_live_… or wsp_staging_… with 64 hex chars.',
    );
  }
}

String inferBaseUrl(String apiKey) {
  if (apiKey.startsWith('wsp_staging_')) {
    return 'https://staging-api.waysdrop.com';
  }
  if (apiKey.startsWith('wsp_live_')) {
    return 'https://api.waysdrop.com';
  }
  return 'https://staging-api.waysdrop.com';
}
