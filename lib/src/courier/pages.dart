import 'dart:async';

import 'json_read.dart';

/// One page of a list, newest first.
final class CourierPage<T> {
  CourierPage._(
    this.json, {
    required this.items,
    required this.limit,
    required this.nextCursor,
  });

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The items of this page. It can be empty while more pages follow.
  final List<T> items;

  /// The page size used.
  final int limit;

  /// Send it as `cursor`, with the same filters, for the next page. Null on the
  /// last page.
  final String? nextCursor;
}

CourierPage<T> Function(Object?) pageOf<T>(
        T Function(Map<String, dynamic>) fromJson) =>
    (value) {
      final json = asMap(value);
      final page = read(json, 'page', asMap);
      return CourierPage._(
        json,
        items: read(json, 'items', listOf(objectOf(fromJson))),
        limit: read(page, 'limit', asInt),
        nextCursor: read(page, 'nextCursor', nullable(asString)),
      );
    };

/// What a list method gives. Use it in one of two ways:
///
/// ```dart
/// // Every item, page after page.
/// await for (final job in courier.listJobs()) {
///   print(job.id);
/// }
///
/// // One page.
/// final result = await courier.listJobs(limit: 50).page();
/// ```
///
/// Nothing is sent until you do one of them. The next page is asked for only
/// when you get there, and no more once you stop listening (`break`, `first`,
/// `take`). A failed page is an error of the stream. Listening again starts
/// again.
final class CourierList<T> extends Stream<T> {
  /// The list methods of the client make these.
  CourierList(this._load, [this._cursor]);

  final Future<CourierPage<T>> Function(String? cursor) _load;
  final String? _cursor;

  /// The page at your `cursor` (the first one without it).
  Future<CourierPage<T>> page() => _load(_cursor);

  // One `yield` for each page, empty ones too: that is where a stream that
  // nobody listens to any more stops.
  Stream<CourierPage<T>> _pages() async* {
    var cursor = _cursor;
    do {
      final page = await _load(cursor);
      yield page;
      cursor = page.nextCursor;
    } while (cursor != null && cursor.isNotEmpty);
  }

  @override
  StreamSubscription<T> listen(
    void Function(T item)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      _pages().expand((page) => page.items).listen(onData,
          onError: onError, onDone: onDone, cancelOnError: cancelOnError);
}
