// Runs example/courier/practice_job.dart as a program, against a stand-in for
// practice mode that moves one job stop by stop.
// These start `dart` itself, which is slow on a small CI runner.
@TestOn('vm')
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:test/test.dart';

import 'support/contract_document.dart';
import 'support/stub_server.dart';

const key = 'wsc_test_PRIVATEKEY';
const code = '0482';
const rider = '0193b2f4-0000-7000-8000-00000000a101';

Object? exampleData(String name) =>
    (exampleOf(operations.firstWhere((o) => o.name == name).success.$2)!
        as Map<String, dynamic>)['data'];

Map<String, dynamic> object(Object? value) =>
    Map<String, dynamic>.of(value! as Map<String, dynamic>);

/// One practice job with a pickup and [drops] drop-offs.
final class PracticeStandIn {
  PracticeStandIn(int drops) {
    final job = object(exampleData('getJob'));
    final request = object(
        (object(exampleData('listJobRequests'))['items'] as List<dynamic>)
            .first);
    final template = object((job['stops'] as List<dynamic>).first);
    stops = [
      for (var i = 0; i <= drops; i++)
        {
          ...template,
          'id': 'stop-$i',
          'kind': i == 0 ? 'PICKUP' : 'DROPOFF',
          'position': i == 0 ? 1 : i,
          'status': 'PENDING',
          'codeRequired': true,
        }
    ];
    final practice = object(request['practice'] ?? job['practice']);
    practice['dropoffCode'] = code;
    base = {...job, 'id': jobId, 'practice': practice};
    open = {...request, 'id': jobId};
  }

  static const jobId = '0193b2f4-0000-7000-8000-00000000d001';

  late final List<Map<String, dynamic>> stops;
  late final Map<String, dynamic> base;
  late final Map<String, dynamic> open;
  var done = 0;

  Map<String, dynamic> get job => {
        ...base,
        'status': done == stops.length ? 'DELIVERED' : 'ASSIGNED',
        'riderId': rider,
        'nextStopId': done == stops.length ? null : stops[done]['id'],
        'stops': stops,
      };

  Reply handle(Seen request) {
    final path = request.path.replaceFirst('/api/courier', '');
    if (request.headers['api-key'] != key) {
      return Answer.error(401, 'API_KEY_INVALID');
    }
    switch ((request.method, path.split('/').sublist(1))) {
      case ('GET', ['me']):
        final me = object(exampleData('getCourierAccount'));
        me['key'] = {...object(me['key']), 'mode': 'test'};
        return Answer.data(me);
      case ('POST', ['practice', 'jobs']):
        return Answer.data({
          ...object(exampleData('createPracticeJob')),
          'jobId': jobId,
        }, status: 201);
      case ('GET', ['jobs', 'requests']):
        return Answer.data({
          'items': [open],
          'page': {'limit': 20, 'nextCursor': null},
        });
      case ('POST', ['jobs', jobId, 'accept']):
        return Answer.data({
          'status': 'ASSIGNED',
          'payBy': null,
          'job': null,
        });
      case ('GET', ['jobs', jobId]):
        return Answer.data(job);
      case ('POST', ['stops', _, 'arrive']):
        stops[done]['status'] = 'ARRIVED';
        return Answer.data(exampleData('arriveAtStop'));
      case ('GET', ['stops', _, 'pickup-code']):
        return Answer.data(
            {...object(exampleData('getPickupCode')), 'code': code});
      case ('POST', ['practice', 'jobs', jobId, 'events']):
        stops[done]['status'] = 'COMPLETED';
        done++;
        return Answer.data(exampleData('playPracticeEvent'));
      case ('POST', ['stops', _, 'complete']):
        if (request.json['code'] != code) {
          return Answer.error(400, 'CODE_INVALID');
        }
        stops[done]['status'] = 'COMPLETED';
        done++;
        return Answer.data(exampleData('completeStop'));
      case ('GET', ['practice', 'events']):
        final event = readJsonFile(
            'contract/courier/fixtures/webhooks/v2/job.completed.json');
        (object(event['data'])['object'] as Map<String, dynamic>)['id'] = jobId;
        return Answer.data({
          'items': [event]
        });
      default:
        return Answer.error(404, 'ROUTE_NOT_FOUND');
    }
  }
}

void main() {
  late Stub stub;
  setUp(() async => stub = await Stub.start());
  tearDown(() => stub.close());

  Future<ProcessResult> run(List<String> args, [String apiKey = key]) =>
      Process.run(
        Platform.resolvedExecutable,
        ['example/courier/practice_job.dart', ...args],
        environment: {
          'WAYSDROP_COURIER_KEY': apiKey,
          'WAYSDROP_COURIER_BASE_URL': stub.url,
        },
      );

  for (final (scenario, drops) in [('simple', 1), ('three_drops', 3)]) {
    test('runs the $scenario job to the end, and prints no code', () async {
      stub.handle = PracticeStandIn(drops).handle;
      final result = await run([scenario]);
      expect(result.stderr, isEmpty);
      expect(result.exitCode, 0);
      final out = result.stdout as String;
      expect(out, contains('PICKUP 1 done'));
      for (var i = 1; i <= drops; i++) {
        expect(out, contains('DROPOFF $i done'));
      }
      expect(out, contains('The job is DELIVERED'));
      expect(out, contains('Event: job.completed'));
      expect(out, isNot(contains(code)));
      expect(out, isNot(contains('PRIVATE')));
      expect(stub.seen.first.path, '/api/courier/me');
      expect(
          stub.seen
              .firstWhere((s) => s.path == '/api/courier/practice/jobs')
              .json['scenario'],
          scenario);
    });
  }

  test('a failed call says what and what to do', () async {
    stub.handle = (_) => Answer.error(401, 'API_KEY_REVOKED');
    final result = await run([]);
    expect(result.exitCode, 1);
    expect(
        result.stderr,
        allOf(contains('getCourierAccount: '), contains('(API_KEY_REVOKED)'),
            contains('What to do: '), contains('corr-1')));
    expect('${result.stdout}${result.stderr}', isNot(contains('PRIVATE')));
  });
}
