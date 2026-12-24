// Chosen where there is no `dart:io`: the web.

const bool onWeb = true;

const String platformName = 'web';

Stream<List<int>> openPath(String path) =>
    throw UnsupportedError('Files by path need a server.');

String networkCode(Object error) => '';
