// What the README says must compile, and the web must be refused.
// These start `dart` itself, which is slow on a small CI runner.
@TestOn('vm')
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:test/test.dart';

import '../tool/generate_courier.dart' show dartExecutable;

/// The variables the shorter README examples take as given.
const _given = '''
Future<void> example(CourierClient courier, String jobId, String stopId,
    String riderId, String actionId, String code, RiderLocation location,
    CourierEvent event) async {
''';

Directory _scratch(String name) {
  final directory = Directory('.dart_tool/$name');
  if (directory.existsSync()) directory.deleteSync(recursive: true);
  return directory..createSync(recursive: true);
}

void main() {
  test('every Dart example of the README compiles', () async {
    final readme = File('README.md').readAsStringSync();
    final start = readme.indexOf('## Courier API');
    final section = readme.substring(start, readme.indexOf('\n## ', start + 3));
    final blocks = [
      for (final m
          in RegExp(r'^```dart\n(.*?)^```', multiLine: true, dotAll: true)
              .allMatches(section))
        m[1]!
    ];
    expect(blocks.length, greaterThanOrEqualTo(7));

    final directory = _scratch('courier_readme');
    addTearDown(() => directory.deleteSync(recursive: true));
    for (final (i, block) in blocks.indexed) {
      File('${directory.path}/block_$i.dart').writeAsStringSync(
          block.contains(' main(')
              ? block
              : "import 'package:waysdrop/courier.dart';\n\n$_given$block}\n");
    }
    final result = await Process.run(
        dartExecutable(), ['analyze', '--no-fatal-warnings', directory.path]);
    expect(result.exitCode, 0, reason: '${result.stdout}');
    expect('${result.stdout}', isNot(contains('error -')));
  });

  test('the client refuses to run on the web', () async {
    final directory = _scratch('courier_web');
    addTearDown(() => directory.deleteSync(recursive: true));
    File('${directory.path}/main.dart').writeAsStringSync('''
import 'package:waysdrop/courier.dart';

void main() {
  try {
    CourierClient(apiKey: 'wsc_test_abc');
    print('MADE');
  } on UnsupportedError catch (e) {
    print('REFUSED \${e.message}');
  }
}
''');
    final compiled = await Process.run(dartExecutable(), [
      'compile',
      'js',
      '-o',
      '${directory.path}/main.js',
      '${directory.path}/main.dart',
    ]);
    expect(compiled.exitCode, 0, reason: '${compiled.stdout}');
    File('${directory.path}/run.cjs').writeAsStringSync(
        "globalThis.self = globalThis;\nrequire('./main.js');\n");
    final result = await Process.run('node', ['${directory.path}/run.cjs']);
    expect(
        result.stdout,
        allOf(startsWith('REFUSED CourierClient works on your server'),
            contains('your own server')),
        reason: '${result.stderr}');
  },
      skip: Process.runSync('which', ['node']).exitCode == 0
          ? null
          : 'needs node to run the compiled web program');
}
