@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:mirrors';

import 'package:test/test.dart';
import 'package:waysdrop/courier.dart';

import '../tool/generate_courier.dart';
import 'support/contract_document.dart';
import 'support/courier_calls.dart';
import 'support/stub_server.dart';

const _key = 'wsc_test_contract';

/// The client's methods that are not an operation.
const _notOperations = {'close', 'toString', 'noSuchMethod'};

Set<String> _methodsOfTheClient() => {
      for (final member in reflectClass(CourierClient).instanceMembers.values)
        if (member.isRegularMethod && !member.isPrivate && !member.isOperator)
          MirrorSystem.getName(member.simpleName)
    }.difference(_notOperations);

/// The text of each part of a form, by name.
Map<String, String> _formOf(Seen request) {
  final boundary =
      request.headers['content-type']!.split('boundary=').last.trim();
  final body = latin1.decode(request.bytes);
  final parts = body.split('--$boundary');
  return {
    for (final part in parts.sublist(1, parts.length - 1))
      RegExp('name="([^"]+)"').firstMatch(part)!.group(1)!: part.substring(
          part.indexOf('\r\n\r\n') + 4, part.length - '\r\n'.length),
  };
}

Object? _sent(Object? result) => jsonDecode(jsonEncode(result));

void main() {
  late Stub stub;
  late CourierClient courier;

  setUpAll(() async {
    stub = await Stub.start();
    courier = CourierClient(apiKey: _key, baseUrl: stub.url, maxRetries: 0);
  });
  tearDownAll(() async {
    courier.close();
    await stub.close();
  });

  test('the client has one method for each operation, under its name', () {
    final names = {for (final operation in operations) operation.name};
    expect(names, hasLength(29));
    expect(_methodsOfTheClient(), names);
    expect(courierExampleCalls.keys.toSet(), names);
  });

  group('the request and answer are those of the contract:', () {
    for (final operation in operations) {
      test(operation.name, () async {
        final (status, content) = operation.success;
        final data = (exampleOf(content)! as Map<String, dynamic>)['data'];
        stub.seen.clear();
        stub.handle = (_) => Answer.data(data, status: status);

        final result = await courierExampleCalls[operation.name]!(courier);

        final request = stub.seen.single;
        expect(request.method, operation.method);
        final template = operation.path.replaceAllMapped(
            RegExp(r'\{(\w+)\}'), (m) => '(?<${m[1]}>[A-Za-z0-9_-]+)');
        final path = RegExp('^$template\$').firstMatch(request.path);
        expect(path, isNotNull, reason: request.path);

        final query = <String, String>{};
        var keyed = false;
        for (final parameter in operation.parameters) {
          final name = parameter['name'] as String;
          switch (parameter['in']) {
            case 'path':
              expect(path!.namedGroup(name), '${exampleOf(parameter)}');
            case 'query':
              final example = exampleOf(parameter);
              // The key in the address is what the API refuses.
              if (name != 'api-key') query[name] = '$example';
            case 'header':
              keyed = keyed || name == 'Idempotency-Key';
          }
        }
        expect(request.uri.queryParameters, query);
        expect(request.headers['api-key'], _key);
        expect(request.headers['accept'], 'application/json');
        expect(request.headers.containsKey('idempotency-key'), keyed);

        switch (operation.body) {
          case null:
            expect(request.bytes, isEmpty);
          case MapEntry(key: 'application/json', :final value):
            expect(request.headers['content-type'], 'application/json');
            expect(request.json, exampleOf(value));
            expect(
                problems(request.json, value['schema'] as Map<String, dynamic>),
                isEmpty);
          case MapEntry(:final key, :final value):
            expect(key, 'multipart/form-data');
            final form = _formOf(request);
            final schema = resolve(value['schema'] as Map<String, dynamic>);
            for (final name in schema['required'] as List<dynamic>) {
              expect(form, contains(name));
            }
            expect(form.keys.last, 'file');
            expect(latin1.encode(form.remove('file')!), courierImage);
            final properties = schema['properties'] as Map<String, dynamic>;
            expect(form, {
              for (final name in form.keys)
                name: '${exampleOf({'schema': properties[name]})}'
            });
        }

        // What came back is what was sent.
        if (result case final CourierPage<Object?> page) {
          expect(page.json, data);
          expect(_sent(page.items), (data as Map<String, dynamic>)['items']);
          expect(page.nextCursor,
              (data['page'] as Map<String, dynamic>)['nextCursor']);
        } else {
          expect(_sent(result), data);
        }
      });
    }
  });

  test('the generated files are those of the copied contract', () {
    for (final entry in generateFormatted().entries) {
      expect(File(entry.key).readAsStringSync(), entry.value,
          reason: '${entry.key} is old: '
              'run dart run tool/generate_courier.dart');
    }
  });

  test('every error code, with its status', () {
    final schema = resolve({r'$ref': '#/components/schemas/CourierErrorCode'});
    final rows = RegExp(r'^\| `([A-Z_]+)` \| (\d+) \|', multiLine: true)
        .allMatches(schema['description'] as String);
    final documented = {for (final row in rows) row[1]!: int.parse(row[2]!)};
    expect(documented, isNotEmpty);
    expect({for (final e in courierErrorCodes.entries) e.key: e.value.status},
        documented);
    expect(
        documented.keys, containsAll(schema['enum'] as List<dynamic>? ?? []));
  });

  test('the ten event types', () {
    expect(eventTypesOf(readContract()), hasLength(10));
    expect(courierEventTypes, eventTypesOf(readContract()));
  });
}
