import 'contract.dart';

/// A call that did not work. Switch on [code], never on [message]; for a code
/// you don't know, go by [statusCode].
///
/// It never contains your API key. A mistake in the call itself, such as an
/// empty id, is an [ArgumentError] instead, before anything is sent.
///
/// ```dart
/// try {
///   await courier.acceptJob(jobId, AcceptJobRequest(riderId: riderId));
/// } on CourierError catch (e) {
///   print('${e.code}: ${e.nextStep} (${e.correlationId})');
/// }
/// ```
final class CourierError implements Exception {
  /// The client makes these. Make one yourself only in your own tests.
  CourierError({
    required this.operation,
    required this.code,
    required this.message,
    required this.nextStep,
    this.statusCode,
    this.details = const CourierErrorDetails({}),
    this.correlationId,
    this.retryAfterSeconds,
    this.idempotencyKey,
  });

  /// The method you called, such as `acceptJob`.
  final String operation;

  /// The stable name of the problem, one of [CourierErrorCode]. New ones can
  /// appear.
  final String code;

  /// What went wrong, for people.
  final String message;

  /// What to do now, in a sentence for you and your team.
  final String nextStep;

  /// The HTTP status. Null when there was no answer.
  final int? statusCode;

  /// More about it, for your code. Which parts are there depends on [code].
  final CourierErrorDetails details;

  /// The id of this call. Log it, and send it to Waysdrop support. Null when
  /// there was no answer.
  final String? correlationId;

  /// Wait this long before you try again. Null when Waysdrop didn't say.
  final int? retryAfterSeconds;

  /// The key this write was sent with, also when the client made it. Send it
  /// again to repeat the same action safely. Null for a call that has none.
  final String? idempotencyKey;

  @override
  String toString() => 'CourierError: $code on $operation: $message '
      '(status $statusCode, correlationId $correlationId). $nextStep';
}

/// `details` of an error. A part that is not there is null.
final class CourierErrorDetails {
  /// Wraps the `details` of an answer.
  const CourierErrorDetails(this.json);

  /// Everything Waysdrop sent, parts of a newer API included.
  final Map<String, dynamic> json;

  /// `VALIDATION_FAILED`: one entry for each bad field.
  List<FieldError> get errors => [
        if (json['errors'] case final List<dynamic> entries)
          for (final entry in entries)
            if (entry case {'field': final String _, 'message': final String _})
              FieldError.fromJson(entry as Map<String, dynamic>)
      ];

  /// `STOPS_INVALID_INPUT`: the bad field.
  String? get field => _text('field');

  /// A finer reason, for example one of [RiderIneligibleReason] with
  /// `RIDER_NOT_ELIGIBLE`.
  String? get reason => _text('reason');

  /// `STOP_TRANSITION_CONFLICT`: why a drop-off can't be failed yet, one of
  /// [StopFailRefusal].
  String? get refusal => _text('refusal');

  /// `STOP_TRANSITION_CONFLICT`: when the stop can be failed.
  DateTime? get canFailAt => DateTime.tryParse(_text('canFailAt') ?? '');

  /// `STOP_TRANSITION_CONFLICT`: when the last wait ends.
  DateTime? get graceEndsAt => DateTime.tryParse(_text('graceEndsAt') ?? '');

  /// `CODE_INVALID`: tries left. Null when no code was sent.
  int? get attemptsLeft => _number('attemptsLeft');

  /// `CODE_LOCKED`, `RATE_LIMITED` and `SERVICE_BUSY`: how long to wait.
  int? get retryAfterSeconds => _number('retryAfterSeconds');

  /// `TOO_FAR_FROM_STOP`: how far the rider is, in metres.
  int? get distanceM => _number('distanceM');

  /// `JOB_RIDER_CHANGED`: who has the job now. It can be missing: read the job.
  String? get riderId => _text('riderId');

  /// `API_KEY_SCOPE_REQUIRED`: the permission the key lacks.
  String? get scope => _text('scope');

  /// `API_KEY_SCOPE_REQUIRED`: the permissions the key has.
  List<String>? get keyScopes => switch (json['keyScopes']) {
        final List<dynamic> scopes => scopes.whereType<String>().toList(),
        _ => null,
      };

  /// `RATE_LIMITED`: which limit.
  String? get limit => _text('limit');

  /// `RATE_LIMITED`: the most it allows.
  int? get max => _number('max');

  String? _text(String key) => switch (json[key]) {
        final String text => text,
        _ => null,
      };

  int? _number(String key) => switch (json[key]) {
        final num number => number.round(),
        _ => null,
      };
}

/// You stopped a call with its `CourierCancelToken`.
///
/// A write may already have happened: send the same call again with
/// [idempotencyKey] and nothing happens twice.
final class CourierCancelled implements Exception {
  /// The client makes these.
  CourierCancelled(this.operation, this.idempotencyKey);

  /// The method you called.
  final String operation;

  /// The key of this write. Null for a call that has none.
  final String? idempotencyKey;

  @override
  String toString() => 'CourierCancelled: $operation was stopped';
}
