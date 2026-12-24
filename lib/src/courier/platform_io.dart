// What needs `dart:io`. platform_web.dart stands in where there is none.

import 'dart:io';

const bool courierOnWeb = false;

Stream<List<int>> openCourierPath(String path) => File(path).openRead();

/// The operating system's number for a failed connection, and nothing else of
/// the error: its text could hold the request.
String courierNetworkCode(Object error) => switch (error) {
      SocketException(:final osError?) => ' (OS error ${osError.errorCode})',
      _ => '',
    };
