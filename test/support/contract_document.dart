// Reads the copied contract, and checks values against its schemas. It knows
// only the parts of JSON Schema that this contract uses.

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

Object? _plain(Object? node) => switch (node) {
      final YamlMap map => {
          for (final e in map.entries) '${e.key}': _plain(e.value)
        },
      final YamlList list => [for (final item in list) _plain(item)],
      _ => node,
    };

final contract = _plain(loadYaml(
        File('contract/courier/openapi/courier-api.yaml').readAsStringSync()))
    as Map<String, dynamic>;

Map<String, dynamic> readJsonFile(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// What a `$ref` of [root] points to, followed to the end.
Map<String, dynamic> resolve(Map<String, dynamic> node,
    [Map<String, dynamic>? root]) {
  var current = node;
  while (current.containsKey(r'$ref')) {
    final ref = current[r'$ref'] as String;
    Object? target = root ?? contract;
    for (final part in ref.substring(2).split('/')) {
      target = (target as Map<String, dynamic>)[part];
    }
    current = target as Map<String, dynamic>;
  }
  return current;
}

/// Every way [value] breaks [schema]. Empty when it fits.
List<String> problems(Object? value, Map<String, dynamic> schema,
    {Map<String, dynamic>? root, String at = r'$'}) {
  final found = <String>[];
  List<String> check(Object? v, Object? s, String where) =>
      problems(v, s as Map<String, dynamic>, root: root, at: where);

  if (schema.containsKey(r'$ref')) {
    found.addAll(check(value, resolve(schema, root), at));
  }
  if (schema['allOf'] case final List<dynamic> all) {
    for (final part in all) {
      found.addAll(check(value, part, at));
    }
  }
  for (final word in ['oneOf', 'anyOf']) {
    if (schema[word] case final List<dynamic> choices) {
      if (!choices.any((c) => check(value, c, at).isEmpty)) {
        found.add('$at fits none of $word');
      }
    }
  }

  final types = switch (schema['type']) {
    final String one => [one],
    final List<dynamic> many => many.cast<String>(),
    _ => const <String>[],
  };
  bool isA(String type) => switch (type) {
        'object' => value is Map,
        'array' => value is List,
        'string' => value is String,
        'integer' => value is int,
        'number' => value is num,
        'boolean' => value is bool,
        'null' => value == null,
        _ => false,
      };
  if (types.isNotEmpty && !types.any(isA)) {
    return [...found, '$at is not ${types.join(' or ')}: $value'];
  }
  if (schema['enum'] case final List<dynamic> allowed
      when !allowed.contains(value)) {
    found.add('$at is not one of $allowed');
  }
  if (schema.containsKey('const') && schema['const'] != value) {
    found.add('$at is not ${schema['const']}');
  }
  if (value is String) {
    if (schema['pattern'] case final String pattern
        when !RegExp(pattern).hasMatch(value)) {
      found.add('$at does not match $pattern');
    }
  }
  if (value is List && schema['items'] != null) {
    for (var i = 0; i < value.length; i++) {
      found.addAll(check(value[i], schema['items'], '$at[$i]'));
    }
  }
  if (value is Map<String, dynamic>) {
    final properties =
        schema['properties'] as Map<String, dynamic>? ?? const {};
    for (final name in schema['required'] as List<dynamic>? ?? const []) {
      if (!value.containsKey(name)) found.add('$at.$name is missing');
    }
    for (final entry in value.entries) {
      if (properties.containsKey(entry.key)) {
        found.addAll(
            check(entry.value, properties[entry.key], '$at.${entry.key}'));
      } else if (schema['additionalProperties'] == false) {
        found.add('$at.${entry.key} is not in the contract');
      }
    }
  }
  return found;
}

/// One operation of the contract, with what the test needs from it.
final class Operation {
  Operation(this.name, this.method, this.path, this.node, this.shared);

  final String name;
  final String method;

  /// The template, such as `/api/courier/jobs/{jobId}`.
  final String path;
  final Map<String, dynamic> node;

  /// The parameters of the path item.
  final List<dynamic> shared;

  List<Map<String, dynamic>> get parameters => [
        for (final p in [
          ...shared,
          ...node['parameters'] as List<dynamic>? ?? const []
        ])
          resolve(p as Map<String, dynamic>)
      ];

  /// The media type and its content of the request body.
  MapEntry<String, Map<String, dynamic>>? get body {
    final body = node['requestBody'] as Map<String, dynamic>?;
    if (body == null) return null;
    final content = resolve(body)['content'] as Map<String, dynamic>;
    final first = content.entries.first;
    return MapEntry(first.key, first.value as Map<String, dynamic>);
  }

  /// Status and content of the successful answer.
  (int, Map<String, dynamic>) get success {
    final responses = node['responses'] as Map<String, dynamic>;
    final entry = responses.entries.firstWhere((e) => e.key.startsWith('2'));
    final response = resolve(entry.value as Map<String, dynamic>);
    final content = response['content'] as Map<String, dynamic>;
    return (
      int.parse(entry.key),
      content['application/json'] as Map<String, dynamic>
    );
  }
}

/// The example of a body, an answer or a parameter.
Object? exampleOf(Map<String, dynamic> holder) {
  if (holder.containsKey('example')) return holder['example'];
  if (holder['examples'] case final Map<String, dynamic> examples) {
    return resolve(examples.values.first as Map<String, dynamic>)['value'];
  }
  return resolve(holder['schema'] as Map<String, dynamic>)['example'];
}

final operations = [
  for (final path in (contract['paths'] as Map<String, dynamic>).entries)
    for (final method in (path.value as Map<String, dynamic>).entries)
      if (const {'get', 'post', 'patch', 'delete', 'put'}.contains(method.key))
        Operation(
          (method.value as Map<String, dynamic>)['operationId'] as String,
          method.key.toUpperCase(),
          path.key,
          method.value as Map<String, dynamic>,
          (path.value as Map<String, dynamic>)['parameters']
                  as List<dynamic>? ??
              const [],
        )
];
