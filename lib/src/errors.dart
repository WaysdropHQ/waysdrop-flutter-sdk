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

  /// The API's machine-readable code from `details.code` (e.g.
  /// PACKAGE_SIZE_REMOVED), or null.
  String? get code {
    final code = details?['code'];
    return code is String ? code : null;
  }

  @override
  String toString() => 'WaysdropException: $message (status $statusCode)';
}

enum ApiKeyType { secret, public }

final _secretKeyPattern = RegExp(r'^wsp_(live|staging)_[a-f0-9]{64}$');
final _publicKeyPattern = RegExp(r'^wsp_pub_(live|staging)_[a-f0-9]{64}$');

ApiKeyType inferKeyType(String apiKey) {
  if (_publicKeyPattern.hasMatch(apiKey)) return ApiKeyType.public;
  if (_secretKeyPattern.hasMatch(apiKey)) return ApiKeyType.secret;
  throw ArgumentError(
    'Invalid API key format. Expected wsp_live_/wsp_staging_ or wsp_pub_live_/wsp_pub_staging_ with 64 hex chars.',
  );
}

void validateApiKey(String apiKey) {
  if (!_secretKeyPattern.hasMatch(apiKey) &&
      !_publicKeyPattern.hasMatch(apiKey)) {
    throw ArgumentError(
      'Invalid API key format. Expected wsp_live_/wsp_staging_ or wsp_pub_live_/wsp_pub_staging_ with 64 hex chars.',
    );
  }
}

String inferBaseUrl(String apiKey) {
  if (apiKey.contains('_staging_')) {
    return 'https://staging-api.waysdrop.com';
  }
  if (apiKey.contains('_live_')) {
    return 'https://api.waysdrop.com';
  }
  return 'https://staging-api.waysdrop.com';
}
