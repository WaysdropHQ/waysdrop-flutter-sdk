// What needs `dart:io`. platform_web.dart stands in where there is none.

import 'dart:io';

const bool onWeb = false;

/// `android`, `ios`, `linux`, `macos`, `windows` or `fuchsia`.
final String platformName = Platform.operatingSystem;

Stream<List<int>> openPath(String path) => File(path).openRead();

/// The operating system's number for a failed connection, and nothing else of
/// the error: its text could hold the request.
String networkCode(Object error) => switch (error) {
      SocketException(:final osError?) => ' (OS error ${osError.errorCode})',
      _ => '',
    };
