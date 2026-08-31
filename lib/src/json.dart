T? castData<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw == null) return null;
  if (raw is! Map<String, dynamic>) {
    throw FormatException('Expected JSON object, got ${raw.runtimeType}');
  }
  return fromJson(raw);
}

List<T> castList<T>(dynamic raw, T Function(Map<String, dynamic>) fromJson) {
  if (raw is! List) {
    throw FormatException('Expected JSON array, got ${raw.runtimeType}');
  }
  return raw
      .map((item) => fromJson(item as Map<String, dynamic>))
      .toList(growable: false);
}
