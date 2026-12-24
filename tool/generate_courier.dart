/// Writes the generated half of `package:waysdrop/courier.dart` from the copy of
/// the Courier API contract in `contract/courier`: every type, error code and
/// method, with the contract's own words as doc comments.
///
/// ```bash
/// # copy the contract from a checkout of waysdrop-api-spec, then generate
/// dart run tool/generate_courier.dart ../waysdrop-api-spec origin/v2
/// # only generate
/// dart run tool/generate_courier.dart
/// ```
///
/// The ref is read with `git show`, so that checkout is not touched. A schema
/// shape this file does not know is an error, never a guess.
library;

import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

const contractDir = 'contract/courier';
const contractFile = '$contractDir/openapi/courier-api.yaml';
const eventSchemas = 'schemas/webhooks/v2';
const eventFixtures = 'fixtures/webhooks/v2';

const contractOutput = 'lib/src/courier/contract.dart';
const operationsOutput = 'lib/src/courier/operations.dart';
const callsOutput = 'test/support/courier_calls.dart';

const _header =
    '// Made by tool/generate_courier.dart from the API contract. Do not edit:\n'
    '// run `dart run tool/generate_courier.dart`.\n';

// ---------------------------------------------------------------- reading

Object? _plain(Object? node) => switch (node) {
      YamlMap() => <String, dynamic>{
          for (final entry in node.entries)
            entry.key as String: _plain(entry.value)
        },
      YamlList() => [for (final item in node) _plain(item)],
      _ => node,
    };

Map<String, dynamic> _map(Object? node) => node as Map<String, dynamic>;

Map<String, dynamic> readContract() =>
    _map(_plain(loadYaml(File(contractFile).readAsStringSync())));

Map<String, dynamic> readJson(String path) =>
    _map(jsonDecode(File(path).readAsStringSync()));

/// One operation of the contract.
typedef Operation = ({
  String name,
  String method,
  String path,
  Map<String, dynamic> node,
});

List<Operation> operationsOf(Map<String, dynamic> contract) => [
      for (final path in _map(contract['paths']).entries)
        for (final method in _map(path.value).entries)
          (
            name: _map(method.value)['operationId'] as String,
            method: method.key.toUpperCase(),
            path: path.key,
            node: _map(method.value),
          )
    ];

/// The event types, in the contract's order.
List<String> eventTypesOf(Map<String, dynamic> contract) =>
    _map(contract['webhooks']).keys.toList();

/// Follows a local `$ref`.
Map<String, dynamic> deref(
    Map<String, dynamic> contract, Map<String, dynamic> node) {
  final ref = node[r'$ref'] as String?;
  if (ref == null) return node;
  return ref.substring(2).split('/').fold(contract, (at, key) => _map(at[key]));
}

/// The success answer of an operation.
({int status, Map<String, dynamic> example, Map<String, dynamic> schema})
    answerOf(Operation operation) {
  final entry = _map(operation.node['responses'])
      .entries
      .firstWhere((e) => e.key.startsWith('2'));
  final media = _map(_map(_map(entry.value)['content'])['application/json']);
  final parts = _map(media['schema'])['allOf'] as List;
  return (
    status: int.parse(entry.key),
    example: _map(media['example']),
    schema: _map(_map(_map(parts[1])['properties'])['data']),
  );
}

/// The request body of an operation, or null.
({String type, Map<String, dynamic> schema, Map<String, dynamic> example})?
    bodyOf(Operation operation) {
  final body = operation.node['requestBody'];
  if (body == null) return null;
  final content = _map(_map(body)['content']).entries.single;
  final media = _map(content.value);
  return (
    type: content.key,
    schema: _map(media['schema']),
    example: _map(media['example']),
  );
}

List<Map<String, dynamic>> parametersOf(
        Map<String, dynamic> contract, Operation operation) =>
    [
      for (final p in (operation.node['parameters'] as List?) ?? const [])
        deref(contract, _map(p))
    ];

/// `code -> (status, meaning, todo)` from the table in the contract.
Map<String, ({int status, String meaning, String todo})> errorCodesOf(
    Map<String, dynamic> contract) {
  final schema =
      _map(_map(_map(contract['components'])['schemas'])['CourierErrorCode']);
  final row =
      RegExp(r'^\| `(\w+)` \| (\d+) \| (.+?) \| (.+?) \|$', multiLine: true);
  final rows = {
    for (final m in row.allMatches(schema['description'] as String))
      m[1]!: (status: int.parse(m[2]!), meaning: m[3]!, todo: m[4]!)
  };
  return {
    for (final code in (schema['enum'] as List).cast<String>())
      code: rows[code] ?? (throw StateError('$code is not in the table'))
  };
}

// ---------------------------------------------------------------- names

String _upperFirst(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

String pascal(String text) => text
    .split(RegExp(r'[._:\-]'))
    .map((part) =>
        _upperFirst(part == part.toUpperCase() ? part.toLowerCase() : part))
    .join();

/// `PRICE_TOO_LOW`, `jobs:read` and `job.requested` as Dart member names.
String member(String value) {
  final name = pascal(value);
  final camel = name[0].toLowerCase() + name.substring(1);
  const reserved = {'return': 'returnToSender'};
  return reserved[camel] ?? camel;
}

String _quote(String text) {
  final escaped = text
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$');
  return "'$escaped'";
}

String _doc(String? text, [String pad = '']) {
  if (text == null || text.trim().isEmpty) return '';
  return text
      .trimRight()
      .split('\n')
      .map((line) => '${'$pad/// ${line.trimRight()}'.trimRight()}\n')
      .join();
}

/// Nicer names than the ones the schema's place gives.
const _names = {
  'CourierAccountKeyMode': 'CourierKeyMode',
  'CourierAccountLiveAccess': 'LiveAccess',
  'PickupTimingUrgency': 'PickupUrgency',
  'JobAppOnly': 'AppOnlyReason',
  'JobCustomerDetails': 'CustomerDetails',
  'PracticeHelpStandHere': 'PracticePoint',
  'PracticeHelpStandTooFar': 'PracticePoint',
  'AcceptJobResultStatus': 'AcceptStatus',
  'PickupCodeConfirmBy': 'PickupConfirmBy',
  'UploadProofRequestKind': 'ProofKind',
  'RiderLocationsResultResult': 'RiderLocationResult',
  'RiderLocationResultReason': 'LocationRefusal',
  'VehiclePaperPaper': 'PaperKind',
  'VehicleType_': 'VehicleTypeRef',
  'JobRequestedDataOffer': 'EventOffer',
  'JobChangedDataStop': 'EventStop',
  'JobCompletedDataStop': 'EventStop',
  'JobChangedDataChange': 'JobChange',
  'JobRequestClosedDataCloseReason': 'JobCloseReason',
  'JobUnassignedDataReason': 'JobUnassignedReason',
};

/// Words for a class that stands in two places.
const _about = {
  'PracticePoint': 'A place to stand, in a practice job.',
  'EventStop': 'One stop, as an event tells it.',
};

/// Classes another one extends: every field of the parent is in it.
const _extends = {'InvitedRider': 'Rider'};

const _jobOrRequestKinds = ['Job', 'JobRequest'];

// ---------------------------------------------------------------- types

/// How one schema looks in Dart.
class _Type {
  _Type(this.name, {this.read = '', this.write, this.literal});

  /// The Dart type, without `?`.
  final String name;

  /// An expression of type `T Function(Object?)`.
  final String read;

  /// Turns the expression back into JSON. Null: it already is.
  final String Function(String value)? write;

  /// A Dart expression for a value of the contract's example.
  final String Function(Object? value)? literal;

  bool nullable = false;
}

class _Field {
  _Field(this.key, this.type, this.required, this.doc);

  final String key;
  final _Type type;
  final bool required;
  final String? doc;

  bool get optionalType => type.nullable || !required;
  String get dartType => '${type.name}${optionalType ? '?' : ''}';
}

class _Generator {
  _Generator(this.contract) {
    for (final operation in operationsOf(contract)) {
      final body = bodyOf(operation);
      if (body != null) _collectRequests(body.schema);
    }
  }

  final Map<String, dynamic> contract;

  late final Map<String, dynamic> schemas =
      _map(_map(contract['components'])['schemas']);

  /// Component schemas a request body reaches.
  final requestSchemas = <String>{};

  /// Declarations by name, in the order they were first needed.
  final declarations = <String, String>{};

  /// The shape each name was made from, to refuse two shapes with one name.
  final _shapes = <String, String>{};

  /// Request classes: name to fields, for the example calls.
  final _requestFields = <String, List<_Field>>{};

  void _collectRequests(Object? node) {
    if (node is List) return node.forEach(_collectRequests);
    if (node is! Map<String, dynamic>) return;
    final ref = node[r'$ref'] as String?;
    if (ref != null) {
      final name = ref.split('/').last;
      if (requestSchemas.add(name)) _collectRequests(schemas[name]);
      return;
    }
    node.values.forEach(_collectRequests);
  }

  // ------------------------------------------------------------ one schema

  _Type typeOf(Map<String, dynamic> schema, String name,
      {required bool request}) {
    final ref = schema[r'$ref'] as String?;
    if (ref != null) {
      if (ref.endsWith('envelope.json')) return _event();
      return component(ref.split('/').last);
    }
    final choice = (schema['anyOf'] ?? schema['oneOf']) as List?;
    if (choice != null) {
      final options = [for (final c in choice) _map(c)];
      final rest = options.where((o) => o['type'] != 'null').toList();
      if (rest.length == 1 && options.length == 2) {
        return typeOf(rest.single, name, request: request)..nullable = true;
      }
      throw UnsupportedError('Unknown choice at $name');
    }
    var type = schema['type'];
    var nullable = (schema['enum'] as List?)?.contains(null) ?? false;
    if (type is List) {
      final rest = type.where((t) => t != 'null').toList();
      if (rest.length != 1) throw UnsupportedError('Unknown types at $name');
      nullable = nullable || rest.length != type.length;
      type = rest.single;
    }
    return _plainType(schema, type as String?, name, request: request)
      ..nullable = nullable;
  }

  _Type _plainType(Map<String, dynamic> schema, String? type, String name,
      {required bool request}) {
    final constant = schema['const'];
    if (schema['enum'] != null || constant is String) {
      final values = constant is String
          ? [constant]
          : (schema['enum'] as List).whereType<String>().toList();
      return _enum(
          _enumName(name, values), values, schema['description'] as String?);
    }
    switch (constant is bool ? 'boolean' : type) {
      case 'string':
        if (schema['contentMediaType'] != null) {
          return _Type('CourierFile',
              literal: (_) => 'CourierFile.bytes(courierImage)');
        }
        if (schema['format'] == 'date-time') {
          return _Type('DateTime',
              read: 'asTime',
              write: (v) => '$v.toUtc().toIso8601String()',
              literal: (v) => 'DateTime.parse(${_quote(v as String)})');
        }
        return _Type('String',
            read: 'asString', literal: (v) => _quote(v as String));
      case 'integer':
        return _Type('int', read: 'asInt', literal: (v) => '$v');
      case 'number':
        return _Type('double', read: 'asDouble', literal: (v) => '$v');
      case 'boolean':
        return _Type('bool', read: 'asBool', literal: (v) => '$v');
      case 'array':
        final item =
            typeOf(_map(schema['items']), _singular(name), request: request);
        final write = item.write;
        return _Type(
          'List<${item.name}>',
          read: 'listOf(${item.read})',
          write: write == null
              ? null
              : (v) => '[for (final item in $v) ${write('item')}]',
          literal: (v) =>
              '[${(v as List).map((e) => item.literal!(e)).join(', ')}]',
        );
      case 'object':
        if (schema['properties'] == null) {
          return _Type('Map<String, dynamic>', read: 'asMap');
        }
        return _class(_names[name] ?? name, schema, request: request);
    }
    throw UnsupportedError('Unknown schema at $name: $schema');
  }

  /// `RiderLocationsResultResults` -> `RiderLocationsResultResult`.
  String _singular(String name) =>
      name.endsWith('s') ? name.substring(0, name.length - 1) : name;

  /// The named enum of the contract that this inline one is part of, or its own.
  String _enumName(String name, List<String> values) {
    // `JobChangedData` + `Status`, and `EventStop` + `Kind`.
    for (final subject in ['Job', 'Stop', 'Rider', 'Vehicle']) {
      if (!name.startsWith(subject) && !name.startsWith('Event$subject')) {
        continue;
      }
      for (final field in ['Status', 'Kind', 'Approval']) {
        if (!name.endsWith(field)) continue;
        final known = schemas['$subject$field'];
        final all = known == null ? null : _map(known)['enum'] as List?;
        if (all != null && values.every(all.contains)) return '$subject$field';
      }
    }
    return _names[name] ?? name;
  }

  _Type _enum(String name, List<String> values, String? description) {
    final named = schemas[name];
    if (named != null) {
      values = (_map(named)['enum'] as List).cast<String>();
      description = _map(named)['description'] as String?;
    }
    final shape = values.join(',');
    final before = _shapes[name];
    if (before == null) {
      _shapes[name] = shape;
      declarations[name] = _enumDeclaration(name, values, description);
    } else if (before != shape) {
      throw StateError('Two different enums are called $name');
    }
    return _Type(name,
        read: '$name._read', literal: (v) => '$name.${member(v as String)}');
  }

  String _enumDeclaration(
      String name, List<String> values, String? description) {
    // "- `VALUE`: what it means" lines of the description, one per value.
    final about = {
      for (final m in RegExp(r'^- `([^`]+)`:\s*(.+)$', multiLine: true)
          .allMatches(description ?? ''))
        m[1]!: _upperFirst(m[2]!)
    };
    final head = description == null
        ? 'One of: ${values.map((v) => '`$v`').join(', ')}.'
        : description.split(RegExp(r'\n\n- |\n- ')).first.trimRight();
    final out = StringBuffer()
      ..write(_doc('$head\n\n'
          'It is the text of the API itself. A newer API can send a value that '
          'is not listed here, so a `switch` needs a default branch.'))
      ..writeln(
          'extension type const $name._(String value) implements String {');
    for (final value in values) {
      out
        ..write(_doc(about[value] ?? '`$value`', '  '))
        ..writeln(
            '  static const ${member(value)} = $name._(${_quote(value)});')
        ..writeln();
    }
    out
      ..write(_doc('Every value this version of the SDK knows.', '  '))
      ..writeln('  static const values = [${values.map(member).join(', ')}];')
      ..writeln()
      ..write(_doc('False for a value from a newer API.', '  '))
      ..writeln('  bool get isKnown => values.contains(this);')
      ..writeln()
      ..writeln(
          '  static $name _read(Object? value) => $name._(asString(value));')
      ..writeln('}');
    return out.toString();
  }

  _Type component(String name) {
    final schema = _map(schemas[name]);
    if (schema['enum'] != null) {
      return _enum(name, (schema['enum'] as List).cast<String>(),
          schema['description'] as String?);
    }
    if (name == 'MoneyWire') {
      return _Type('MoneyWire', read: 'asMoney', write: (v) => '$v.toJson()');
    }
    if (name == 'JobOrRequest') return _jobOrRequest(schema);
    return _class(name, schema, request: requestSchemas.contains(name));
  }

  // ------------------------------------------------------------ classes

  _Type _class(String name, Map<String, dynamic> schema,
      {required bool request}) {
    final type = _Type(
      name,
      read: 'objectOf($name.fromJson)',
      write: (v) => '$v.toJson()',
      literal: (v) => _construct(name, _map(v)),
    );
    final properties = _map(schema['properties']);
    final required =
        ((schema['required'] as List?) ?? const []).cast<String>().toSet();
    final shape = jsonEncode([
      for (final p in properties.entries)
        [p.key, _map(p.value)['type'], required.contains(p.key)]
    ]);
    final before = _shapes[name];
    if (before != null) {
      if (before != shape) throw StateError('Two different classes: $name');
      return type;
    }
    _shapes[name] = shape;
    declarations[name] = ''; // keeps its place before what it needs

    final fields = <_Field>[];
    for (final property in properties.entries) {
      final node = _map(property.value);
      // Which kind of object it is: the Dart class says that.
      if (property.key == 'object' && node['const'] != null) continue;
      // A field of the parent has the parent's type.
      final parent = _extends[name];
      final owner = parent != null &&
              _map(_map(schemas[parent])['properties'])
                  .containsKey(property.key)
          ? parent
          : name;
      var fieldName = '$owner${pascal(property.key)}';
      // `Vehicle.type` is a small object, `VehicleType` is its own schema.
      if (schemas.containsKey(fieldName) && node['properties'] != null) {
        fieldName = '${fieldName}_';
      }
      fields.add(_Field(
        property.key,
        typeOf(node, fieldName, request: request),
        required.contains(property.key),
        node['description'] as String?,
      ));
    }
    final words = _about[name] ?? schema['description'] as String?;
    final object = _map(properties['object'] ?? <String, dynamic>{})['const'];
    if (request) {
      _requestFields[name] = fields;
      declarations[name] = _requestDeclaration(name, words, fields);
    } else {
      declarations[name] =
          _answerDeclaration(name, words, fields, object as String?);
    }
    return type;
  }

  String _construct(String name, Map<String, dynamic> example) {
    final args = [
      for (final field in _requestFields[name]!)
        if (example.containsKey(field.key))
          '${field.key}: ${field.type.literal!(example[field.key])}'
    ];
    return '$name(${args.join(', ')})';
  }

  String _requestDeclaration(String name, String? words, List<_Field> fields) {
    // A field left out stays as it is, so sending null has its own switch.
    final clearable =
        fields.where((f) => !f.required && f.type.nullable).toList();
    final upload = fields.any((f) => f.type.name == 'CourierFile');
    String flag(_Field f) => 'clear${_upperFirst(f.key)}';
    final out = StringBuffer()
      ..write(_doc(words ?? 'What you send.'))
      ..writeln('final class $name {')
      ..write(_doc(
          upload
              ? 'What to upload.'
              : 'Give what the call needs; leave the rest out.',
          '  '))
      ..writeln('  const $name({');
    for (final f in fields) {
      out.writeln('    ${f.required ? 'required ' : ''}this.${f.key},');
    }
    for (final f in clearable) {
      out.writeln('    this.${flag(f)} = false,');
    }
    out.writeln('  });');
    for (final f in fields) {
      out
        ..writeln()
        ..write(_doc(f.doc, '  '))
        ..writeln('  final ${f.dartType} ${f.key};');
    }
    for (final f in clearable) {
      out
        ..writeln()
        ..write(_doc('True sends `${f.key}: null`.', '  '))
        ..writeln('  final bool ${flag(f)};');
    }
    out.writeln();
    if (upload) {
      out
        ..write(_doc(
            'The text fields of the form. The file goes after them.', '  '))
        ..writeln('  Map<String, String> toFields() => {');
      for (final f in fields.where((f) => f.type.name != 'CourierFile')) {
        out.writeln('        ${_entry(f)},');
      }
      out
        ..writeln('      };')
        ..writeln('}');
      return out.toString();
    }
    out.write(_doc('The body as it is sent.', '  '));
    if (clearable.isEmpty) {
      out.writeln('  Map<String, dynamic> toJson() => {');
    } else {
      out.writeln('  Map<String, dynamic> toJson() {');
      for (final f in clearable) {
        out
          ..writeln('    if (${flag(f)} && ${f.key} != null) {')
          ..writeln("      throw ArgumentError('Give ${f.key} or ${flag(f)}, "
              "not both.');")
          ..writeln('    }');
      }
      out.writeln('    return {');
    }
    for (final f in fields) {
      if (clearable.contains(f)) {
        out.writeln("if (${flag(f)}) '${f.key}': null else ${_entry(f)},");
      } else {
        out.writeln('${_entry(f)},');
      }
    }
    out.writeln(clearable.isEmpty ? '};' : '};\n}');
    out.writeln('}');
    return out.toString();
  }

  /// The map entry that puts a field back into JSON.
  String _entry(_Field f) {
    final write = f.type.write;
    if (!f.required) {
      return "if (${f.key} case final value?) '${f.key}': "
          "${write?.call('value') ?? 'value'}";
    }
    if (write == null) return "'${f.key}': ${f.key}";
    if (f.type.nullable) {
      return "'${f.key}': switch (${f.key}) "
          "{ null => null, final value => ${write('value')} }";
    }
    return "'${f.key}': ${write(f.key)}";
  }

  String _answerDeclaration(
      String name, String? words, List<_Field> fields, String? object) {
    final sealed = _jobOrRequestKinds.contains(name);
    final parent = _extends[name];
    final inherited = parent == null
        ? const <String>{}
        : _map(_map(schemas[parent])['properties']).keys.toSet();
    final base = sealed ? 'JobOrRequest' : parent;
    final extended = _extends.containsValue(name);
    // `id`, `status` and `livemode` are declared by `JobOrRequest`.
    bool declared(String key) =>
        sealed && const ['id', 'status', 'livemode'].contains(key);

    final out = StringBuffer()
      ..write(_doc(words ?? 'Part of an answer.'))
      ..writeln('${extended ? '' : 'final '}class $name'
          '${base == null ? '' : ' extends $base'} {')
      ..writeln('  $name._(')
      ..writeln('    ${base == null ? 'this' : 'super'}.json, {');
    for (final f in fields) {
      out.writeln('    required '
          '${inherited.contains(f.key) ? 'super' : 'this'}.${f.key},');
    }
    out
      ..writeln('  })${base == null ? '' : ' : super._()'};')
      ..writeln()
      ..write(_doc(
          'Reads the JSON of the API. Throws a [FormatException] when a field '
              'is missing or of the wrong kind.',
          '  '))
      ..writeln('  factory $name.fromJson(Map<String, dynamic> json) => '
          '$name._(')
      ..writeln('        json,');
    for (final f in fields) {
      final read = f.optionalType ? 'nullable(${f.type.read})' : f.type.read;
      out.writeln("        ${f.key}: read(json, '${f.key}', $read),");
    }
    out.writeln('      );');
    if (base == null) {
      out
        ..writeln()
        ..write(_doc(
            'The JSON as Waysdrop sent it, fields of a newer API included.',
            '  '))
        ..writeln('  final Map<String, dynamic> json;');
    }
    for (final f in fields.where((f) => !inherited.contains(f.key))) {
      out
        ..writeln()
        ..write(declared(f.key)
            ? '  @override\n'
            : _doc(
                (f.doc ?? '').trim().isEmpty
                    ? 'The `${f.key}` of the API.'
                    : f.doc,
                '  '))
        ..writeln('  final ${f.dartType} ${f.key};');
    }
    out
      ..writeln()
      ..write(base == null
          ? _doc('The fields this version knows, as JSON.', '  ')
          : '  @override\n')
      ..writeln('  Map<String, dynamic> toJson() => {');
    if (object != null) out.writeln("        'object': ${_quote(object)},");
    for (final f in fields) {
      out.writeln('        ${_entry(f)},');
    }
    out
      ..writeln('      };')
      ..writeln('}');
    return out.toString();
  }

  _Type _jobOrRequest(Map<String, dynamic> schema) {
    const name = 'JobOrRequest';
    final type = _Type(name,
        read: 'objectOf($name.fromJson)', write: (v) => '$v.toJson()');
    if (declarations.containsKey(name)) return type;
    const words = 'What `getJob` gives: a [Job] that is yours, or a '
        '[JobRequest] you can still accept or decline. Switch on it.';
    declarations[name] = '''
${_doc(words)}sealed class $name {
  $name._(this.json);

  factory $name.fromJson(Map<String, dynamic> json) => switch (json['object']) {
        'job' => Job.fromJson(json),
        'job_request' => JobRequest.fromJson(json),
        _ => UnknownJobOrRequest._(json),
      };

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. It keeps this id from request to the end.
  String get id;

  /// Where it is now.
  JobStatus get status;

  /// True: a real job. False: a practice job.
  bool get livemode;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson();
}

/// A kind of job a newer API sends. Read [json].
final class UnknownJobOrRequest extends $name {
  UnknownJobOrRequest._(super.json) : super._();

  @override
  String get id => read(json, 'id', asString);

  @override
  JobStatus get status => read(json, 'status', JobStatus._read);

  @override
  bool get livemode => read(json, 'livemode', asBool);

  @override
  Map<String, dynamic> toJson() => json;
}
''';
    component('JobStatus');
    component('JobRequest');
    component('Job');
    return type;
  }

  // ------------------------------------------------------------ events

  _Type _event() {
    final type = _Type('CourierEvent',
        read: 'objectOf(CourierEvent.fromJson)', write: (v) => '$v.toJson()');
    if (declarations.containsKey('CourierEvent')) return type;
    declarations['CourierEvent'] = '';
    final webhooks = _map(contract['webhooks']);
    final classes = StringBuffer();
    for (final eventType in webhooks.keys) {
      final post = _map(_map(webhooks[eventType])['post']);
      final schema = readJson('$contractDir/$eventSchemas/$eventType.v1.json');
      final object = _map(_map(schema[r'$defs'])['Object']);
      final base = pascal(eventType);
      _class(
          '${base}Data',
          {
            ...object,
            'description': 'What a `$eventType` event says: its `data.object`.',
          },
          request: false);
      classes.writeln('''
${_doc('`$eventType`: ${post['summary']}\n\n${post['description']}')}final class ${base}Event extends CourierEvent {
  ${base}Event._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(${base}Data.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => '$eventType';

  @override
  final String apiVersion;

  @override
  final DateTime createdAt;

  @override
  final bool livemode;

  @override
  final String accountId;

  @override
  final int sequence;

  /// The job, rider or vehicle after the change (`data.object`).
  final ${base}Data data;
}
''');
    }
    final cases = [
      for (final eventType in webhooks.keys)
        '        ${_quote(eventType)} => ${pascal(eventType)}Event._(json),'
    ].join('\n');
    declarations['CourierEvent'] = '''
/// The event types Waysdrop sends a courier company about jobs, riders and
/// vehicles. The website's test button also sends `ping`.
const courierEventTypes = <String>[
${webhooks.keys.map((t) => '  ${_quote(t)},').join('\n')}
];

/// An event Waysdrop sent you. Make one with `constructCourierEvent`, then
/// switch on it: each class has its own typed `data`. New types can appear, and
/// `ping` (the website's test button) is one you meet at once, so keep a default
/// branch: do nothing there and answer 2xx.
///
/// The same event can come twice: remember [id] and skip one you have handled.
/// Events can come out of order: skip one whose [sequence] is lower than the
/// last you used for the same [objectId].
sealed class CourierEvent {
  CourierEvent._(this.json);

  /// An event from its JSON. It checks no signature: for a webhook use
  /// `constructCourierEvent`. Throws a [FormatException] when an event of a
  /// known type does not have its fields.
  factory CourierEvent.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
$cases
        _ => UnknownCourierEvent._(json),
      };

  /// The whole body, fields of a newer API included.
  final Map<String, dynamic> json;

  /// `evt_` and a UUID.
  String get id;

  /// What happened, such as `job.requested`.
  String get type;

  /// The shape of the body.
  String? get apiVersion;

  /// When it happened.
  DateTime? get createdAt;

  /// True: a real job. False: a practice job. For a `ping` it follows the
  /// webhook address: true on a live one.
  bool? get livemode;

  /// The Waysdrop account your webhook address belongs to.
  String? get accountId;

  /// Goes up for each job, rider or vehicle. It can jump.
  int? get sequence;

  /// The id of the job, rider or vehicle it is about (`data.object.id`).
  /// Empty when the body has none.
  String get objectId => switch (json['data']) {
        {'object': {'id': final String id}} => id,
        _ => '',
      };

  /// Only the fields that changed, as they were before, when known.
  Map<String, dynamic>? get previous => switch (json['data']) {
        {'previous': final Map<String, dynamic> previous} => previous,
        _ => null,
      };

  /// The whole body.
  Map<String, dynamic> toJson() => json;
}

$classes/// A type this version does not know: one of a newer API, or `ping` from the
/// website's test button. Do nothing with it and answer 2xx.
final class UnknownCourierEvent extends CourierEvent {
  UnknownCourierEvent._(super.json) : super._();

  /// Empty when the body has none (Waysdrop always sends one).
  @override
  String get id => _text('id') ?? '';

  /// Empty when the body has none.
  @override
  String get type => _text('type') ?? '';

  @override
  String? get apiVersion => _text('apiVersion');

  @override
  DateTime? get createdAt => DateTime.tryParse(_text('createdAt') ?? '');

  @override
  bool? get livemode => switch (json['livemode']) {
        final bool live => live,
        _ => null,
      };

  @override
  String? get accountId => switch (json['account']) {
        {'id': final String id} => id,
        _ => null,
      };

  @override
  int? get sequence => switch (json['sequence']) {
        final int sequence => sequence,
        _ => null,
      };

  String? _text(String key) => switch (json[key]) {
        final String text => text,
        _ => null,
      };
}
''';
    return type;
  }

  // ------------------------------------------------------------ codes

  String errorCodes() {
    const own = {
      'CONNECTION_FAILED': 'Made by the SDK: there was no answer.',
      'REQUEST_TIMED_OUT': 'Made by the SDK: no answer in time.',
      'UNEXPECTED_RESPONSE':
          'Made by the SDK: the answer is not from the courier API.',
    };
    final codes = errorCodesOf(contract);
    final out = StringBuffer()
      ..write(_doc('Every error code by name, to compare with '
          '`CourierError.code`:\n'
          '`if (e.code == CourierErrorCode.codeInvalid)`. New codes can '
          'appear: fall back on `CourierError.statusCode`.'))
      ..writeln('abstract final class CourierErrorCode {');
    for (final e in codes.entries) {
      out
        ..write(_doc(
            '${e.value.status}. ${e.value.meaning}\n\n${e.value.todo}', '  '))
        ..writeln('  static const ${member(e.key)} = ${_quote(e.key)};')
        ..writeln();
    }
    for (final e in own.entries) {
      out
        ..write(_doc(e.value, '  '))
        ..writeln('  static const ${member(e.key)} = ${_quote(e.key)};')
        ..writeln();
    }
    out
      ..writeln('}')
      ..writeln()
      ..write(_doc('Every `details.code` of the Courier API with its HTTP '
          'status, what it means and what to do.'))
      ..writeln('const courierErrorCodes =')
      ..writeln(
          '    <String, ({int status, String meaning, String nextStep})>{');
    for (final e in codes.entries) {
      out.writeln('  ${_quote(e.key)}: (\n'
          '    status: ${e.value.status},\n'
          '    meaning: ${_quote(e.value.meaning)},\n'
          '    nextStep: ${_quote(e.value.todo)},\n'
          '  ),');
    }
    out.writeln('};');
    return out.toString();
  }

  // ------------------------------------------------------------ methods

  /// The method of one operation, and the example call the tests make.
  ({String method, String call}) operation(Operation op) {
    final parameters = parametersOf(contract, op);
    List<Map<String, dynamic>> inside(String where) =>
        parameters.where((p) => p['in'] == where).toList();
    final answer = answerOf(op).schema;
    final data = deref(contract, answer);
    final paged =
        _map(data['properties'] ?? <String, dynamic>{}).containsKey('page');

    final positional = <String>[];
    final callArgs = <String>[];
    var path = op.path.replaceFirst('/api/courier', '');
    for (final p in inside('path')) {
      final id = p['name'] as String;
      positional.add('String $id');
      callArgs.add(_quote(_map(p['schema'])['example'] as String));
      path = path.replaceFirst('{$id}', '\${pathId($id)}');
    }

    final body = bodyOf(op);
    var send = '';
    if (body != null) {
      final name = (body.schema[r'$ref'] as String).split('/').last;
      final type = component(name);
      final upload = body.type == 'multipart/form-data';
      positional.add('$name body');
      callArgs.add(
          type.literal!(upload ? {...body.example, 'file': ''} : body.example));
      send = upload
          ? 'fields: body.toFields(), file: body.file,'
          : 'json: body.toJson(),';
    }

    final named = <String>[];
    final query = <String>[];
    for (final p in inside('query')) {
      final name = p['name'] as String;
      final schema = _map(p['schema']);
      // The shared filter's name says which list it is for.
      final type = schema['enum'] == null
          ? typeOf(schema, name, request: true)
          : typeOf({...schema, 'description': p['description']},
              name == 'state' ? 'JobStateFilter' : 'RiderStatusFilter',
              request: true);
      final required = p['required'] == true;
      named.add('${required ? 'required ' : ''}${type.name}'
          '${required ? '' : '?'} $name');
      if (name != 'cursor') {
        final value = type.name == 'int' ? '$name?.toString()' : name;
        query.add("'$name': $value");
      }
      callArgs.add('$name: ${type.literal!(schema['example'])}');
    }

    final keyed = inside('header').any((p) => p['name'] == 'Idempotency-Key');
    if (keyed) named.add('String? idempotencyKey');
    named.addAll([
      'String? correlationId',
      'Duration? timeout',
      'CourierCancelToken? cancel',
    ]);
    final options = 'CourierCallOptions('
        '${keyed ? 'idempotencyKey: idempotencyKey, ' : ''}'
        'correlationId: correlationId, timeout: timeout, cancel: cancel)';

    final summary = op.node['summary'] as String;
    final about = (op.node['description'] as String)
        .split(RegExp(r'\n\n(?:\*\*Errors to handle\*\*|Any call can also)'))[0]
        .trimRight();
    final codes = ((op.node['x-error-codes'] as List?) ?? const [])
        .cast<String>()
        .where((c) => !RegExp('^(API_KEY_|IDEMPOTENCY_)').hasMatch(c));
    final errors = codes.isEmpty
        ? ''
        : '\n\n**Errors to handle:** ${codes.map((c) => '`$c`').join(', ')}.';

    final args = [...positional, '{${named.join(', ')},}'].join(', ');
    final head = _doc('$summary.\n\n$about$errors', '  ');
    final String method;
    final String call;
    if (paged) {
      final item = typeOf(
          _map(_map(_map(data['properties'])['items'])['items']), '',
          request: false);
      call = 'courier.${op.name}(${callArgs.join(', ')}).page()';
      method = '$head'
          '  CourierList<${item.name}> ${op.name}($args) {\n'
          "    final call = CourierCall('${op.name}', '${op.method}', '$path',\n"
          '        query: {${query.join(', ')}});\n'
          '    final options = $options;\n'
          '    return CourierList(\n'
          '        (cursor) => _http.send(\n'
          '            call.at(cursor), pageOf(${item.name}.fromJson), '
          'options),\n'
          '        cursor);\n'
          '  }\n';
    } else {
      final type = typeOf(answer, '', request: false);
      call = 'courier.${op.name}(${callArgs.join(', ')})';
      final keyless = op.method != 'GET' && !keyed;
      final constant = send.isEmpty && query.isEmpty && !path.contains(r'$');
      method = '$head'
          '  Future<${type.name}> ${op.name}($args) async => _http.send(\n'
          "      ${constant ? 'const ' : ''}"
          "CourierCall('${op.name}', '${op.method}', '$path',\n"
          '          ${query.isEmpty ? '' : 'query: {${query.join(', ')}},'}'
          '$send${keyless ? 'keyed: false,' : ''}),\n'
          '      ${type.read},\n'
          '      $options);\n';
    }
    return (method: method, call: call);
  }
}

// ---------------------------------------------------------------- output

/// The three generated files by path, not yet formatted.
Map<String, String> generate() {
  final contract = readContract();
  final generator = _Generator(contract);
  final operations = [
    for (final op in operationsOf(contract))
      (name: op.name, made: generator.operation(op))
  ];
  // Schemas no method reaches by itself, but an error carries.
  const wrapped = {
    'ApiSuccessResponse',
    'ApiErrorResponse',
    'CourierErrorCode',
    'MoneyWire',
    'PageInfo',
    'JobRequestPage',
    'JobPage',
    'RiderPage',
    'VehiclePage',
  };
  for (final name in generator.schemas.keys) {
    if (!wrapped.contains(name)) generator.component(name);
  }

  var types = [
    _header,
    "import '../multi_stop.dart' show MoneyWire;\n"
        "import 'files.dart';\n"
        "import 'json_read.dart';\n",
    generator.errorCodes(),
    ...generator.declarations.values,
  ].join('\n');
  // An enum that is only sent never reads one.
  for (final name in generator.declarations.keys) {
    final reader = '  static $name _read(Object? value) => '
        '$name._(asString(value));\n';
    if (RegExp('\\b$name\\._read\\b').hasMatch(types)) continue;
    types = types.replaceFirst(reader, '');
  }

  final methods = '$_header\n'
      "part of 'client.dart';\n\n"
      '/// The calls of the API, one for each operation, under its own name.\n'
      'mixin _Operations {\n'
      '  CourierHttp get _http;\n\n'
      '${operations.map((o) => o.made.method).join('\n')}'
      '}\n';

  final calls = '$_header'
      '// ignore_for_file: prefer_const_constructors\n\n'
      '/// Every operation, called with the values of the contract\'s examples.\n'
      'library;\n\n'
      "import 'package:waysdrop/courier.dart';\n\n"
      '/// The bytes sent as every file.\n'
      'const courierImage = [137, 80, 78, 71, 13, 10, 26, 10];\n\n'
      'final courierExampleCalls =\n'
      '    <String, Future<Object> Function(CourierClient courier)>{\n'
      '${operations.map((o) => "  '${o.name}': (courier) => ${o.made.call},\n").join()}'
      '};\n';

  return {
    contractOutput: types,
    operationsOutput: methods,
    callsOutput: calls,
  };
}

/// The `dart` program that runs this one.
String dartExecutable() {
  final here = File(Platform.resolvedExecutable).parent;
  final name = Platform.isWindows ? 'dart.exe' : 'dart';
  final dart = File('${here.path}/$name');
  return dart.existsSync() ? dart.path : name;
}

/// [generate], formatted as `dart format` would leave it in this package.
Map<String, String> generateFormatted() {
  final made = generate();
  final directory = Directory('.dart_tool/courier_generate')
    ..createSync(recursive: true);
  try {
    final files = {
      for (final entry in made.entries)
        entry.key: File('${directory.path}/${entry.key.split('/').last}')
          ..writeAsStringSync(entry.value)
    };
    final result = Process.runSync(
        dartExecutable(), ['format', ...files.values.map((f) => f.path)]);
    if (result.exitCode != 0) {
      throw StateError('dart format failed: ${result.stderr}');
    }
    return {for (final e in files.entries) e.key: e.value.readAsStringSync()};
  } finally {
    directory.deleteSync(recursive: true);
  }
}

/// Copies the contract from [ref] of the [spec] checkout, without touching it.
void copyContract(String spec, String ref) {
  String git(List<String> args) {
    final result = Process.runSync('git', ['-C', spec, ...args],
        stdoutEncoding: utf8, stderrEncoding: utf8);
    if (result.exitCode != 0) {
      throw StateError('git ${args.join(' ')}: ${result.stderr}');
    }
    return result.stdout as String;
  }

  final commit = git(['rev-parse', '$ref^{commit}']).trim();
  void copy(String path) => File('$contractDir/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(git(['show', '$commit:$path']));

  final old = Directory(contractDir);
  if (old.existsSync()) old.deleteSync(recursive: true);
  copy('openapi/courier-api.yaml');
  copy('$eventSchemas/envelope.json');
  copy('$eventFixtures/signature.json');
  for (final type in eventTypesOf(readContract())) {
    copy('$eventSchemas/$type.v1.json');
    copy('$eventFixtures/$type.json');
  }
  const encoder = JsonEncoder.withIndent('  ');
  final source = {'repository': 'waysdrop-api-spec', 'commit': commit};
  File('$contractDir/SOURCE.json')
      .writeAsStringSync('${encoder.convert(source)}\n');
}

void main(List<String> args) {
  if (args.isNotEmpty) {
    copyContract(args[0], args.length > 1 ? args[1] : 'HEAD');
  }
  for (final entry in generateFormatted().entries) {
    File(entry.key)
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
    stdout.writeln('wrote ${entry.key}');
  }
}
