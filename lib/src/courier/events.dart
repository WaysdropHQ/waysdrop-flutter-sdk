import 'dart:convert';

import '../webhooks.dart';
import 'contract.dart';

/// Checks that a webhook came from Waysdrop, and gives you the event. It needs
/// no API key.
///
/// - [rawBody]: the bytes exactly as they arrived (or that text), not parsed
///   JSON.
/// - [signatureHeader]: the `Waysdrop-Signature` header.
/// - [secrets]: the secret of this webhook address (`whsec_...`), a `String`.
///   While you replace it, pass a `List<String?>` with the new one and the old
///   one; unset ones are skipped.
///
/// Throws a [WebhookSignatureError] when it did not come from Waysdrop, or is
/// more than 5 minutes old: answer with status 400 and do nothing with it.
/// Throws a [FormatException] if a type this version knows does not have its
/// fields, which the API's contract rules out.
///
/// There are ten typed events, `ping` included: the test button on the courier
/// website sends it, and it comes as a [PingEvent]. Do nothing with it and
/// answer 2xx. A type this version does not know still comes through, as an
/// [UnknownCourierEvent].
///
/// ```dart
/// final event = constructCourierEvent(rawBody, signature, secret);
/// switch (event) {
///   case JobRequestedEvent(:final data):
///     print('New request ${data.id}');
///   default: // `ping`, or a type from a newer API
/// }
/// ```
CourierEvent constructCourierEvent(
  Object rawBody,
  String? signatureHeader,
  Object? secrets, {
  int toleranceSeconds = webhookV2DefaultToleranceSeconds,
  int Function()? now,
}) {
  final bytes = switch (rawBody) {
    final List<int> raw => raw,
    final String raw => utf8.encode(raw),
    _ => throw ArgumentError(
        'rawBody must be the raw bytes of the request, not parsed JSON. With '
        'dart:io: await request.expand((chunk) => chunk).toList(). With shelf: '
        'await request.read().expand((chunk) => chunk).toList().'),
  };
  final event = constructWebhookEventV2(bytes, signatureHeader, secrets,
      toleranceSeconds: toleranceSeconds, now: now);
  return CourierEvent.fromJson(event.json);
}
