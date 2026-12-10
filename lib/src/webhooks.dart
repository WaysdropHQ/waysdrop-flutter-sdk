import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'types.dart';

bool verifySignature(
  Uint8List rawBody,
  String? signatureHeader,
  String apiKey,
) {
  if (signatureHeader == null || signatureHeader.isEmpty) return false;
  final hmacSha256 = Hmac(sha256, utf8.encode(apiKey));
  final digest = hmacSha256.convert(rawBody);
  final expected = digest.toString();
  if (expected.length != signatureHeader.length) return false;
  var result = 0;
  for (var i = 0; i < expected.length; i++) {
    result |= expected.codeUnitAt(i) ^ signatureHeader.codeUnitAt(i);
  }
  return result == 0;
}

WebhookEnvelope parseWebhook(Uint8List rawBody) {
  final payload = jsonDecode(utf8.decode(rawBody)) as Map<String, dynamic>;
  if (!payload.containsKey('event') || !payload.containsKey('data')) {
    throw const FormatException('Invalid webhook payload: expected { event, data }');
  }
  return WebhookEnvelope.fromJson(payload);
}

WebhookEnvelope parseWebhookEvent(Uint8List rawBody) => parseWebhook(rawBody);
