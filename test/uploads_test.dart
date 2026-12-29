// `client.uploadImages`: what is sent, and what is refused before sending.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:waysdrop/waysdrop.dart';

import 'support/stub_server.dart';

final apiKey = 'wsp_staging_${'a' * 64}';
const mb = 1024 * 1024;

Uint8List bytes(String text) => latin1.encode(text);
final jpg = bytes('\xff\xd8\xff\xe0 a photo');

/// An `ftyp` box: size, `ftyp`, brand, version, then the compatible brands.
Uint8List ftyp(String brand, [List<String> compatible = const []]) {
  final size = ByteData(4)..setUint32(0, 16 + 4 * compatible.length);
  return Uint8List.fromList([
    ...size.buffer.asUint8List(),
    ...bytes('ftyp$brand\x00\x00\x00\x00${compatible.join()}'),
    ...bytes('rest of the file'),
  ]);
}

Answer ok(List<Object?> urls) => Answer(jsonEncode({
      'success': true,
      'data': {'urls': urls},
    }));

/// The image of each part of the sent form, checking the part's headers.
List<List<int>> sentImages(Seen request) {
  final boundary =
      request.headers['content-type']!.split('boundary=').last.trim();
  final parts = latin1.decode(request.bytes).split('--$boundary');
  expect(parts.first, isEmpty);
  expect(parts.last, '--\r\n');
  const head = '\r\nContent-Disposition: form-data; name="files"; '
      'filename="image"\r\nContent-Type: application/octet-stream\r\n\r\n';
  return [
    for (final part in parts.sublist(1, parts.length - 1))
      if (part.startsWith(head))
        latin1.encode(part.substring(head.length, part.length - 2))
      else
        throw StateError('unexpected part: $part'),
  ];
}

Matcher refused(Object message) =>
    throwsA(isA<ArgumentError>().having((e) => e.message, 'message', message));

void main() {
  late Stub stub;
  late WaysdropClient client;

  setUp(() async {
    stub = await Stub.start();
    client = WaysdropClient(
        apiKey: apiKey, baseUrl: stub.url, displayCurrency: 'NGN');
    stub.handle = (_) => ok(['https://cdn.example/1']);
  });

  tearDown(() async {
    client.close();
    await stub.close();
  });

  test('takes bytes, a stream and a path, in order and without names',
      () async {
    final dir = await Directory.systemTemp.createTemp('waysdrop-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/ada-obi-passport.jpg');
    await file.writeAsBytes([...jpg, ...bytes('3')]);
    // The type is only known after the second part.
    final stream = Stream<List<int>>.fromIterable(
        [jpg.sublist(0, 2), jpg.sublist(2), bytes('2')]);
    stub.handle = (_) => ok([
          'https://cdn.example/1',
          {'error': 'UPLOAD_FAILED'},
          'https://cdn.example/3',
        ]);

    final answer = await client.uploadImages([
      ImageFile.bytes([...jpg, ...bytes('1')]),
      ImageFile.stream(stream),
      ImageFile.path(file.path),
    ]);

    expect([
      for (final u in answer.urls) (u.url, u.error)
    ], [
      ('https://cdn.example/1', null),
      (null, 'UPLOAD_FAILED'),
      ('https://cdn.example/3', null),
    ]);
    final sent = stub.seen.single;
    expect('${sent.method} ${sent.path}', 'POST /file/bulk-upload');
    expect(sent.uri.queryParameters, {'use': 'delivery'});
    expect(sent.headers['api-key'], apiKey);
    expect(sent.headers.containsKey('idempotency-key'), isFalse);
    // Exactly this: no character set added.
    expect(sent.headers['content-type'],
        matches(r'^multipart/form-data; boundary=waysdrop-[0-9a-f-]{36}$'));
    expect(sentImages(sent), [
      for (final n in ['1', '2', '3']) [...jpg, ...bytes(n)]
    ]);
    expect(sent.text, isNot(contains('ada-obi')));
  });

  test('takes every type the API takes, 7 in one call', () async {
    await client.uploadImages([
      for (final image in [
        jpg,
        bytes('\x89PNG\r\n\x1a\n rest'),
        bytes('GIF87a rest'),
        bytes('GIF89a rest'),
        bytes('RIFF\x00\x00\x00\x00WEBPVP8 '),
        ftyp('avif'),
        ftyp('mif1', ['miaf', 'avif']),
      ])
        ImageFile.bytes(image)
    ]);
    expect(sentImages(stub.seen.single), hasLength(7));
  });

  test('9 MB is taken; one byte more is refused before sending', () async {
    final big = Uint8List(9 * mb + 1)..setAll(0, jpg);
    await client
        .uploadImages([ImageFile.bytes(Uint8List.sublistView(big, 0, 9 * mb))]);
    expect(stub.seen, hasLength(1));
    await expectLater(
        client.uploadImages([ImageFile.bytes(jpg), ImageFile.bytes(big)]),
        refused('Image 2 is over 9 MB. Make it smaller. Nothing was sent.'));
    expect(stub.seen, hasLength(1));
  });

  test('an endless stream is not read to the end', () async {
    var given = 0;
    Stream<List<int>> endless() async* {
      for (;;) {
        given += mb;
        yield Uint8List(mb);
      }
    }

    await expectLater(client.uploadImages([ImageFile.stream(endless())]),
        throwsArgumentError);
    expect(given, 10 * mb);
    expect(stub.seen, isEmpty);
  }, timeout: const Timeout(Duration(seconds: 5)));

  test('what the API refuses is refused before sending, with the reason',
      () async {
    final heic =
        matches(r'^Image 1 is a HEIC photo.*JPG or PNG\. Nothing was sent\.$');
    const notImage =
        'Image 1 is not a JPG, PNG, WebP, GIF or AVIF image. Nothing was sent.';
    const count = 'files must be a list of 1 to 7 images. Nothing was sent.';
    for (final (images, message) in <(List<List<int>>, Object)>[
      ([ftyp('heic')], heic),
      (
        [
          ftyp('mif1', ['heic'])
        ],
        heic
      ),
      ([ftyp('mif1')], heic),
      ([ftyp('isom')], notImage),
      ([bytes('%PDF-1.7 a paper')], notImage),
      ([bytes('<svg></svg>')], notImage),
      ([bytes('RIFF\x00\x00\x00\x00WAVE')], notImage),
      ([<int>[]], notImage),
      ([], count),
      (List.filled(8, jpg), count),
    ]) {
      await expectLater(
          client.uploadImages([for (final i in images) ImageFile.bytes(i)]),
          refused(message));
    }
    expect(stub.seen, isEmpty);
  });

  test('a path that does not exist sends nothing', () async {
    await expectLater(
        client.uploadImages(const [ImageFile.path('/no/such/photo.jpg')]),
        throwsA(isA<FileSystemException>()));
    expect(stub.seen, isEmpty);
  });

  test("the API's own refusals come through, with or without a code", () async {
    Future<WaysdropException> failure(Answer answer) async {
      stub.handle = (_) => answer;
      try {
        await client.uploadImages([ImageFile.bytes(jpg)]);
      } on WaysdropException catch (e) {
        return e;
      }
      throw StateError('the call did not fail');
    }

    final tooLarge = await failure(const Answer(
        '{"statusCode":413,"message":"File too large"}',
        status: 413));
    expect((tooLarge.statusCode, tooLarge.code), (413, null));
    final heic = await failure(Answer.error(415, 'UPLOAD_HEIC_UNSUPPORTED'));
    expect((heic.statusCode, heic.code), (415, 'UPLOAD_HEIC_UNSUPPORTED'));
  });
}
