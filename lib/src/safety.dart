// What every client of this package checks before a key or a token leaves.

import 'platform_web.dart' if (dart.library.io) 'platform_io.dart';

/// What can go into a header: visible ASCII. All that Waysdrop issues is.
final visibleAscii = RegExp(r'^[\x21-\x7e]+$');

final _spaceOrBackslash = RegExp(r'[\s\\]');

/// [id] encoded as one part of a path. Encoding leaves `.` and `..` as they
/// are, and an empty part is dropped: each would send the call, with the key,
/// to another route.
String pathSegment(String id) {
  if (id.isEmpty || id == '.' || id == '..') {
    throw ArgumentError('An id is empty, or is "." or "..". Nothing was sent.');
  }
  return Uri.encodeComponent(id);
}

/// [text] as the address of an API, or null when no call could be sent to it.
Uri? parseBaseUrl(String text) {
  if (text.contains(_spaceOrBackslash)) return null;
  final url = Uri.tryParse(text);
  if (url == null || url.host.isEmpty || url.hasQuery || url.hasFragment) {
    return null;
  }
  if (url.scheme != 'http' && url.scheme != 'https') return null;
  if (url.hasPort && (url.port < 1 || url.port > 65535)) return null;
  return url;
}

/// [text] without its last slash, or an [ArgumentError] that does not repeat
/// it (an address can hold a password). In a web page an address such as
/// `/proxy` is the page's own server, so it is taken there.
String checkedBaseUrl(String text, String name, {bool web = onWeb}) {
  final ownServer = web &&
      text.startsWith('/') &&
      !text.contains(_spaceOrBackslash) &&
      !text.contains('?') &&
      !text.contains('#');
  if (!ownServer && parseBaseUrl(text) == null) {
    throw ArgumentError('$name must be a full address, such as '
        'https://api.waysdrop.com, without ? or #.');
  }
  return text.replaceAll(RegExp(r'/$'), '');
}
