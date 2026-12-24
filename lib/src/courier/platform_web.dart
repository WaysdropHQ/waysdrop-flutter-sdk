// Chosen where there is no `dart:io`: the web. The courier client refuses to
// run there, because anyone could copy the key out of a web page.

const bool courierOnWeb = true;

Stream<List<int>> openCourierPath(String path) =>
    throw UnsupportedError('Files by path need a server.');

String courierNetworkCode(Object error) => '';
