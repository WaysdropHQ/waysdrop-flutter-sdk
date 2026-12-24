@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:waysdrop/courier.dart';
import 'package:waysdrop/src/courier/http.dart'
    show courierJitter, courierPlatform, courierRetryWait;

import 'support/contract_document.dart';
import 'support/stub_server.dart';

const key = 'wsc_test_PRIVATE0123456789';
const id = '0193b2f4-0000-7000-8000-00000000d001';
const rider = '0193b2f4-0000-7000-8000-00000000a101';

/// The example answer of an operation.
Object? exampleData(String name) =>
    (exampleOf(operations.firstWhere((o) => o.name == name).success.$2)!
        as Map<String, dynamic>)['data'];

Matcher failsWith(String code, [int? status]) => throwsA(isA<CourierError>()
    .having((e) => e.code, 'code', code)
    .having((e) => e.statusCode, 'statusCode', status));

CourierError errorOf(String code, [int? status, int? retryAfter]) =>
    CourierError(
        operation: 'getJob',
        code: code,
        message: '',
        nextStep: '',
        statusCode: status,
        retryAfterSeconds: retryAfter);

void main() {
  late Stub stub;
  final clients = <CourierClient>[];

  CourierClient client(
      {int maxRetries = 2,
      Duration timeout = const Duration(seconds: 5),
      String? baseUrl}) {
    final made = CourierClient(
        apiKey: key,
        baseUrl: baseUrl ?? stub.url,
        maxRetries: maxRetries,
        timeout: timeout);
    clients.add(made);
    return made;
  }

  setUp(() async {
    stub = await Stub.start();
    courierJitter = () => 0;
  });
  tearDown(() async {
    for (final made in clients) {
      made.close();
    }
    clients.clear();
    await stub.close();
  });

  group('settings', () {
    test('a wrong key is refused at once and never repeated', () {
      for (final wrong in [
        null,
        '',
        'wsp_live_PRIVATE',
        'PRIVATE',
        'wsc_test_PRIVATE\n',
        'wsc_test_PRIV ATE',
        'wsc_test_PRIVATÉ',
      ]) {
        expect(
            () => CourierClient(apiKey: wrong),
            throwsA(isA<ArgumentError>()
                .having((e) => '$e', 'text', isNot(contains('PRIVATE')))),
            reason: '$wrong');
      }
      expect(() => CourierClient(apiKey: 'wsp_live_x'),
          throwsA(predicate((e) => '$e'.contains('merchant key'))));
    });

    test('the address follows the key, and printing shows no key', () {
      expect('${CourierClient(apiKey: 'wsc_live_PRIVATE')}',
          'CourierClient(https://api.waysdrop.com)');
      expect('${CourierClient(apiKey: 'wsc_test_PRIVATE')}',
          'CourierClient(https://api.waysdrop.com)');
      expect('${CourierClient(apiKey: 'wsc_staging_PRIVATE')}',
          'CourierClient(https://staging-api.waysdrop.com)');
      expect('${CourierClient(apiKey: key, baseUrl: 'https://a.example/x//')}',
          'CourierClient(https://a.example/x)');
      expect(() => jsonEncode(client()),
          throwsA(isA<JsonUnsupportedObjectError>()));
    });

    test('unsafe addresses and impossible numbers are refused', () {
      for (final url in [
        'http://api.example.com',
        'ftp://localhost',
        'api.example.com',
        'https://user:pw@a.example',
        'https://a.example/?x=1',
        'https://a.example:99999',
        'https://a.exa mple',
        'http://[bad',
      ]) {
        expect(
            () => CourierClient(apiKey: key, baseUrl: url), throwsArgumentError,
            reason: url);
      }
      CourierClient(apiKey: key, baseUrl: 'http://localhost:1').close();
      CourierClient(apiKey: key, baseUrl: 'http://[::1]:1').close();
      expect(() => CourierClient(apiKey: key, timeout: Duration.zero),
          throwsArgumentError);
      expect(() => CourierClient(apiKey: key, maxRetries: -1),
          throwsArgumentError);
      expect(() => CourierClient(apiKey: key, maxRetries: 11),
          throwsArgumentError);
    });

    test('an Android or iOS app and a web page are refused', () {
      expect(courierPlatform, Platform.operatingSystem);
      addTearDown(() => courierPlatform = Platform.operatingSystem);
      for (final platform in ['android', 'ios', 'web']) {
        courierPlatform = platform;
        expect(
            () => CourierClient(apiKey: key),
            throwsA(isA<UnsupportedError>().having((e) => e.message, 'message',
                allOf(contains('your own server'), isNot(contains(key))))),
            reason: platform);
      }
      for (final platform in ['linux', 'macos', 'windows']) {
        courierPlatform = platform;
        CourierClient(apiKey: key).close();
      }
    });

    test('an id that would reach another route sends nothing', () async {
      final courier = client();
      for (final bad in ['', '.', '..', 'a/b', '$id\n', 'a?b', '%2e%2e']) {
        await expectLater(courier.getJob(bad), throwsArgumentError,
            reason: bad);
        await expectLater(courier.removeRider(bad), throwsArgumentError);
      }
      expect(stub.seen, isEmpty);
    });
  });

  group('idempotency and retries', () {
    test('a retry sends the same key and body; a new action a new key',
        () async {
      var calls = 0;
      stub.handle = (_) =>
          ++calls == 1 ? const Drop() : Answer.data(exampleData('acceptJob'));
      final courier = client();
      await courier.acceptJob(id, const AcceptJobRequest(riderId: rider));
      await courier.acceptJob(id, const AcceptJobRequest(riderId: rider));
      final keys = [for (final s in stub.seen) s.headers['idempotency-key']!];
      expect(keys[0], keys[1]);
      expect(keys[2], isNot(keys[0]));
      expect(keys[0], matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4')));
      expect(stub.seen[0].text, stub.seen[1].text);
    });

    test('your key is sent and is on the error; a bad one sends nothing',
        () async {
      stub.handle = (_) => Answer.error(409, 'JOB_NOT_ACTIVE');
      final courier = client();
      await expectLater(
          courier.acceptJob(id, const AcceptJobRequest(riderId: rider),
              idempotencyKey: 'order:7'),
          throwsA(isA<CourierError>()
              .having((e) => e.idempotencyKey, 'key', 'order:7')));
      expect(stub.seen.single.headers['idempotency-key'], 'order:7');
      for (final bad in ['', 'a b', 'a\n', 'x' * 256]) {
        await expectLater(
            courier.acceptJob(id, const AcceptJobRequest(riderId: rider),
                idempotencyKey: bad),
            throwsArgumentError);
      }
      await expectLater(
          courier.getJob(id, correlationId: 'a b'), throwsArgumentError);
      expect(stub.seen, hasLength(1));
    });

    test('what is sent again, and how long it waits', () {
      int? ms(CourierError e, [int done = 0, double jitter = 0]) =>
          courierRetryWait(e, done, jitter)?.inMilliseconds;
      for (final again in [
        errorOf('CONNECTION_FAILED'),
        errorOf('REQUEST_TIMED_OUT'),
        errorOf('SERVICE_BUSY', 503),
        errorOf('INTERNAL_ERROR', 500),
        errorOf('IDEMPOTENCY_REQUEST_IN_PROGRESS', 409),
        errorOf('RATE_LIMITED', 429),
        errorOf('UNEXPECTED_RESPONSE', 429),
        errorOf('UNEXPECTED_RESPONSE', 500),
        errorOf('UNEXPECTED_RESPONSE', 502),
        errorOf('UNEXPECTED_RESPONSE', 503),
        errorOf('UNEXPECTED_RESPONSE', 504),
      ]) {
        expect(ms(again), 500, reason: '${again.code} ${again.statusCode}');
      }
      for (final once in [
        errorOf('CODE_UNAVAILABLE', 503),
        errorOf('CODE_UNAVAILABLE', 409),
        errorOf('PAYMENT_PROVIDER_ERROR', 503),
        errorOf('A_NEW_CODE', 500),
        errorOf('UNEXPECTED_RESPONSE', 200),
        errorOf('UNEXPECTED_RESPONSE', 404),
        errorOf('VALIDATION_FAILED', 400),
        errorOf('UPLOAD_TOO_LARGE'),
      ]) {
        expect(ms(once), isNull, reason: '${once.code} ${once.statusCode}');
      }
      expect(ms(errorOf('RATE_LIMITED', 429, 2), 0, 0.25), 2250);
      expect(ms(errorOf('RATE_LIMITED', 429, 2), 2), 8000);
      expect(ms(errorOf('RATE_LIMITED', 429, 30), 3, 1), 61000);
      expect(ms(errorOf('RATE_LIMITED', 429, 60)), 60000);
      expect(ms(errorOf('RATE_LIMITED', 429, 61)), isNull);
    });

    test('maxRetries is the number of tries after the first', () async {
      stub.handle = (_) =>
          Answer.error(503, 'SERVICE_BUSY', headers: {'retry-after': '0'});
      for (final retries in [0, 2]) {
        stub.seen.clear();
        await expectLater(client(maxRetries: retries).getJob(id),
            failsWith('SERVICE_BUSY', 503));
        expect(stub.seen, hasLength(retries + 1));
      }
    });

    test('Retry-After is waited out', () async {
      var calls = 0;
      stub.handle = (_) => ++calls == 1
          ? Answer.error(429, 'RATE_LIMITED', headers: {'retry-after': '1'})
          : Answer.data(exampleData('getJob'));
      final watch = Stopwatch()..start();
      await client().getJob(id);
      expect(watch.elapsedMilliseconds, greaterThanOrEqualTo(950));
      expect(stub.seen, hasLength(2));
    });

    test('a cancel ends a try and the wait between two', () async {
      final courier = client();
      stub.handle = (_) => const Silence();
      final during = CourierCancelToken();
      Timer(const Duration(milliseconds: 100), during.cancel);
      await expectLater(
          courier.getJob(id, cancel: during),
          throwsA(isA<CourierCancelled>()
              .having((e) => e.operation, 'operation', 'getJob')));

      stub.seen.clear();
      stub.handle = (_) =>
          Answer.error(429, 'RATE_LIMITED', headers: {'retry-after': '30'});
      final between = CourierCancelToken();
      Timer(const Duration(milliseconds: 200), between.cancel);
      final watch = Stopwatch()..start();
      await expectLater(
          courier.acceptJob(id, const AcceptJobRequest(riderId: rider),
              cancel: between, idempotencyKey: 'k1'),
          throwsA(isA<CourierCancelled>()
              .having((e) => e.idempotencyKey, 'key', 'k1')));
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(stub.seen, hasLength(1));

      // Cancelled before: nothing is sent.
      await expectLater(courier.getJob(id, cancel: between),
          throwsA(isA<CourierCancelled>()));
      expect(stub.seen, hasLength(1));
    });

    test('no answer in time, with or without its first line', () async {
      for (final headers in [false, true]) {
        stub.handle = (_) => Silence(afterHeaders: headers);
        await expectLater(
            client(maxRetries: 0)
                .getJob(id, timeout: const Duration(milliseconds: 150)),
            failsWith('REQUEST_TIMED_OUT'));
      }
    });

    test('a client that cannot abort still times out', () async {
      final courier = CourierClient(
          apiKey: key, httpClient: _NeverAnswers(), maxRetries: 0);
      await expectLater(
          courier.getJob(id, timeout: const Duration(milliseconds: 50)),
          failsWith('REQUEST_TIMED_OUT'));
    });

    test('no connection: nothing of the key or the network error', () async {
      final gone = await ServerSocket.bind('127.0.0.1', 0);
      final url = 'http://127.0.0.1:${gone.port}';
      await gone.close();
      await expectLater(
          client(maxRetries: 0, baseUrl: url).getJob(id),
          throwsA(isA<CourierError>()
              .having((e) => e.code, 'code', 'CONNECTION_FAILED')
              .having((e) => e.statusCode, 'status', isNull)
              .having((e) => '$e', 'text', isNot(contains('PRIVATE')))
              .having((e) => e.message, 'message', isNot(contains('127.0')))));
    });
  });

  group('errors', () {
    test('every field of an error of the API', () async {
      stub.handle = (_) => Answer.error(400, 'VALIDATION_FAILED', details: {
            'errors': [
              {'field': 'riderId', 'message': 'riderId is required'}
            ],
            'retryAfterSeconds': 7,
          });
      await expectLater(
          client().acceptJob(id, const AcceptJobRequest(riderId: rider)),
          throwsA(isA<CourierError>()
              .having((e) => e.operation, 'operation', 'acceptJob')
              .having((e) => e.code, 'code', 'VALIDATION_FAILED')
              .having((e) => e.message, 'message', contains('VALIDATION'))
              .having((e) => e.nextStep, 'nextStep', contains('Next for'))
              .having((e) => e.statusCode, 'status', 400)
              .having((e) => e.correlationId, 'correlationId', 'corr-1')
              .having((e) => e.retryAfterSeconds, 'retryAfter', 7)
              .having((e) => e.idempotencyKey, 'key', isNotNull)
              .having((e) => e.details.errors.single.field, 'field', 'riderId')
              .having((e) => '$e', 'text', isNot(contains('PRIVATE')))));
    });

    test('a code and details this version does not know', () async {
      stub.handle = (_) => Answer.error(418, 'BRAND_NEW',
          details: {'attemptsLeft': 'many', 'somethingElse': true});
      await expectLater(
          client().getJob(id),
          throwsA(isA<CourierError>()
              .having((e) => e.code, 'code', 'BRAND_NEW')
              .having((e) => e.details.attemptsLeft, 'attempts', isNull)
              .having((e) => e.details.json['somethingElse'], 'kept', true)));
    });

    test('an answer that is not ours is never repeated', () async {
      for (final (status, body) in [
        (502, '<html>PRIVATE</html>'),
        (200, '<html>PRIVATE</html>'),
        (200, ''),
        (500, 'null'),
        (503, '"PRIVATE"'),
        (200, '{"PRIVATE":1}'),
        (404, '{"message":"PRIVATE"}'),
      ]) {
        stub.handle = (_) => Answer(body, status: status);
        await expectLater(
            client(maxRetries: 0).getJob(id),
            throwsA(isA<CourierError>()
                .having((e) => e.code, 'code', 'UNEXPECTED_RESPONSE')
                .having((e) => e.statusCode, 'status', status)
                .having((e) => '$e', 'text', isNot(contains('PRIVATE')))),
            reason: '$status $body');
      }
    });

    test('data of the wrong shape names the field, not the value', () async {
      stub.handle = (_) => Answer.data({'company': 'PRIVATE'});
      await expectLater(
          client().getCourierAccount(),
          throwsA(isA<CourierError>()
              .having((e) => e.code, 'code', 'UNEXPECTED_RESPONSE')
              .having((e) => e.message, 'message', contains('`'))
              .having((e) => '$e', 'text', isNot(contains('PRIVATE')))));
    });

    test('new values and fields do not crash', () async {
      final job = {
        ...exampleData('getJob')! as Map<String, dynamic>,
        'status': 'TELEPORTING',
        'newThing': 1,
      };
      stub.handle = (_) => Answer.data(job);
      final read = await client().getJob(id) as Job;
      expect(read.status, 'TELEPORTING');
      expect(read.status.isKnown, isFalse);
      expect(read.json['newThing'], 1);

      stub.handle = (_) => Answer.data({'object': 'parcel_drone'});
      expect(await client().getJob(id), isA<UnknownJobOrRequest>());
    });

    test('a redirect is never followed', () async {
      final other = await Stub.start();
      addTearDown(other.close);
      for (final status in [301, 302, 303, 307, 308]) {
        stub.handle = (_) => Answer('PRIVATE',
            status: status, headers: {'location': '${other.url}/PRIVATE'});
        await expectLater(
            client().getJob(id),
            throwsA(isA<CourierError>()
                .having((e) => e.statusCode, 'status', status)
                .having((e) => e.message, 'message', contains('redirect'))
                .having((e) => '$e', 'text', isNot(contains('PRIVATE')))));
      }
      expect(other.seen, isEmpty);
    });
  });

  group('lists', () {
    /// Three pages, the middle one empty.
    Reply page(Seen request) {
      final job = exampleData('listJobs')! as Map<String, dynamic>;
      final item = (job['items'] as List<dynamic>).first;
      final (items, next) = switch (request.uri.queryParameters['cursor']) {
        null => ([item], 'two'),
        'two' => ([], 'three'),
        _ => ([item, item], null),
      };
      return Answer.data({
        'items': items,
        'page': {'limit': 1, 'nextCursor': next},
      });
    }

    test('every item of every page, with the same filters', () async {
      stub.handle = page;
      final jobs = client().listJobs(state: JobStateFilter.past, limit: 1);
      expect(stub.seen, isEmpty, reason: 'nothing until somebody listens');
      expect(await jobs.toList(), hasLength(3));
      expect([
        for (final s in stub.seen) s.uri.query
      ], [
        'state=PAST&limit=1',
        'state=PAST&limit=1&cursor=two',
        'state=PAST&limit=1&cursor=three',
      ]);
      // Listening again starts again.
      expect(await jobs.length, 3);
      expect(stub.seen, hasLength(6));
    });

    test('one page', () async {
      stub.handle = page;
      final result = await client().listJobs(cursor: 'two').page();
      expect(result.items, isEmpty);
      expect(result.nextCursor, 'three');
      expect(stub.seen, hasLength(1));
    });

    test('no more requests once nobody listens', () async {
      stub.handle = page;
      await for (final _ in client().listJobs()) {
        break;
      }
      await client().listJobs().first;
      await client().listJobs().take(1).toList();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(stub.seen, hasLength(3));
    });

    test('a failure on a later page is an error of the stream', () async {
      stub.handle = (request) => request.uri.queryParameters['cursor'] == null
          ? page(request)
          : Answer.error(400, 'INVALID_CURSOR');
      final got = <Job>[];
      await expectLater(() async {
        await for (final job in client().listJobs()) {
          got.add(job);
        }
      }(), failsWith('INVALID_CURSOR', 400));
      expect(got, hasLength(1));
    });
  });

  group('files', () {
    const image = [1, 2, 3, 250, 13, 10];
    late Directory directory;
    setUp(() => directory = Directory.systemTemp.createTempSync('courier'));
    tearDown(() => directory.deleteSync(recursive: true));

    test('bytes, a stream and a path, each sent whole again', () async {
      final path = '${directory.path}/Ada Example.jpg';
      File(path).writeAsBytesSync(image);
      var calls = 0;
      stub.handle = (_) => (++calls).isOdd
          ? Answer.error(503, 'SERVICE_BUSY', headers: {'retry-after': '0'})
          : Answer.data(exampleData('uploadVehiclePhoto'));
      for (final file in [
        const CourierFile.bytes(image),
        CourierFile.stream(Stream.fromIterable([
          image.sublist(0, 2),
          image.sublist(2),
        ])),
        CourierFile.path(path),
      ]) {
        stub.seen.clear();
        await client()
            .uploadVehiclePhoto(UploadVehiclePhotoRequest(file: file));
        final [first, second] = stub.seen;
        expect(first.bytes, second.bytes);
        final body = latin1.decode(first.bytes);
        expect(body, contains('name="file"; filename="image"'));
        expect(body, contains(latin1.decode(image)));
        expect(body, isNot(contains('Ada')));
      }
    });

    test('over 9 MB is not sent, and reading stops', () async {
      const limit = 9 * 1024 * 1024;
      var chunks = 0;
      Stream<List<int>> endless() async* {
        while (true) {
          chunks++;
          yield Uint8List(1024 * 1024);
        }
      }

      for (final file in [
        CourierFile.bytes(Uint8List(limit + 1)),
        CourierFile.stream(endless()),
      ]) {
        await expectLater(
            client().uploadVehiclePhoto(UploadVehiclePhotoRequest(file: file)),
            failsWith('UPLOAD_TOO_LARGE'));
      }
      expect(chunks, lessThanOrEqualTo(11));
      expect(stub.seen, isEmpty);

      stub.handle = (_) => Answer.data(exampleData('uploadVehiclePhoto'));
      await client().uploadVehiclePhoto(
          UploadVehiclePhotoRequest(file: CourierFile.bytes(Uint8List(limit))));
      expect(stub.seen, hasLength(1));
    });

    test('a missing file, and a cancel while reading', () async {
      await expectLater(
          client().uploadVehiclePhoto(UploadVehiclePhotoRequest(
              file: CourierFile.path('${directory.path}/none'))),
          throwsA(isA<FileSystemException>()));
      final never = StreamController<List<int>>();
      final token = CourierCancelToken();
      Timer(const Duration(milliseconds: 50), token.cancel);
      await expectLater(
          client().uploadVehiclePhoto(
              UploadVehiclePhotoRequest(file: CourierFile.stream(never.stream)),
              cancel: token),
          throwsA(isA<CourierCancelled>()));
      expect(never.hasListener, isFalse);
      expect(stub.seen, isEmpty);
    });
  });

  test('null takes a vehicle back from its rider; left out changes nothing',
      () async {
    stub.handle = (_) => Answer.data(exampleData('updateVehicle'));
    final courier = client();
    await courier.updateVehicle(
        id, const UpdateVehicleRequest(clearRiderId: true));
    await courier.updateVehicle(id, const UpdateVehicleRequest(colour: 'Blue'));
    expect(stub.seen[0].json, {'riderId': null});
    expect(stub.seen[1].json, {'colour': 'Blue'});
  });

  test('money stays text', () async {
    stub.handle = (_) => Answer.data(exampleData('listJobRequests'));
    final page = await client().listJobRequests().page();
    final pay = page.items.first.pay;
    expect(pay.amountMinor, isA<String>());
    expect(parseMinorUnits(pay), BigInt.parse(pay.amountMinor));
  });
}

/// An `http.Client` that ignores the abort.
final class _NeverAnswers extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      Completer<http.StreamedResponse>().future;
}
