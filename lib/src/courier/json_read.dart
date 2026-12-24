// Reads the API's JSON into typed values. A value of the wrong kind is a
// FormatException that names the field and never repeats the value.

import '../multi_stop.dart' show MoneyWire;

Never _wrong(String what) => throw FormatException('is not $what');

String asString(Object? value) => value is String ? value : _wrong('text');

int asInt(Object? value) => switch (value) {
      final int whole => whole,
      final double number when number == number.truncateToDouble() =>
        number.toInt(),
      _ => _wrong('a whole number'),
    };

double asDouble(Object? value) =>
    value is num ? value.toDouble() : _wrong('a number');

bool asBool(Object? value) => value is bool ? value : _wrong('true or false');

DateTime asTime(Object? value) =>
    DateTime.tryParse(asString(value)) ?? _wrong('a date and time');

Map<String, dynamic> asMap(Object? value) =>
    value is Map<String, dynamic> ? value : _wrong('an object');

/// Money stays text in minor units: never a float.
MoneyWire asMoney(Object? value) {
  final json = asMap(value);
  return MoneyWire(
    amountMinor: read(json, 'amountMinor', asString),
    currency: read(json, 'currency', asString),
  );
}

List<T> Function(Object?) listOf<T>(T Function(Object?) item) =>
    (value) => value is List
        ? [for (final element in value) item(element)]
        : _wrong('a list');

T? Function(Object?) nullable<T>(T Function(Object?) convert) =>
    (value) => value == null ? null : convert(value);

T Function(Object?) objectOf<T>(T Function(Map<String, dynamic>) fromJson) =>
    (value) => fromJson(asMap(value));

T read<T>(Map<String, dynamic> json, String key, T Function(Object?) convert) {
  try {
    return convert(json[key]);
  } on FormatException catch (error) {
    throw FormatException('`$key` ${error.message}');
  }
}
