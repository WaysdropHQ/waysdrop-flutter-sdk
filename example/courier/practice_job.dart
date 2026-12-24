// Runs one practice job from start to finish with your test key. No rider
// moves and no money does.
//
//   WAYSDROP_COURIER_KEY=wsc_test_... dart run example/courier/practice_job.dart
//   ... dart run example/courier/practice_job.dart three_drops

import 'dart:io';

import 'package:waysdrop/courier.dart';

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final scenario = switch (args.firstOrNull) {
    'three_drops' => PracticeScenario.threeDrops,
    _ => PracticeScenario.simple,
  };
  try {
    final courier = CourierClient(
      apiKey: env['WAYSDROP_COURIER_KEY'],
      baseUrl: env['WAYSDROP_COURIER_BASE_URL'],
    );
    try {
      await run(courier, scenario);
    } finally {
      courier.close();
    }
  } on CourierError catch (error) {
    stderr
      ..writeln('${error.operation}: ${error.message} (${error.code})')
      ..writeln('What to do: ${error.nextStep}');
    if (error.correlationId case final id?) stderr.writeln('For support: $id');
    exitCode = 1;
  } on ArgumentError catch (error) {
    stderr.writeln('${error.message}');
    exitCode = 1;
  }
}

Future<void> run(CourierClient courier, PracticeScenario scenario) async {
  final account = await courier.getCourierAccount();
  if (account.key.mode != CourierKeyMode.test) {
    throw ArgumentError('This is a live key. Use a test key here.');
  }
  print('Company: ${account.company.name}');

  final made = await courier
      .createPracticeJob(CreatePracticeJobRequest(scenario: scenario));
  final request =
      await courier.listJobRequests().firstWhere((r) => r.id == made.jobId);
  final offer = request.offers.first;
  print('New request with ${request.stops.length} stops');

  final accepted = await courier.acceptJob(
      request.id, AcceptJobRequest(riderId: offer.riderId));
  if (accepted.status != AcceptStatus.assigned) {
    print('Not assigned yet: ${accepted.status}');
    return;
  }
  print('Accepted');

  final riderId = offer.riderId;
  // Run it, stop by stop. `nextStopId` is null when the job is over.
  var job = await courier.getJob(request.id);
  while (job is Job && job.nextStopId != null) {
    await runStop(courier, job, riderId);
    job = await courier.getJob(request.id);
  }
  if (job is Job) print('The job is ${job.status}');

  // The same events your webhook address would get, newest first.
  final events = await courier.listPracticeEvents();
  for (final event in events.items.reversed) {
    if (event.objectId == request.id) print('Event: ${event.type}');
  }
}

Future<void> runStop(CourierClient courier, Job job, String riderId) async {
  final stop = job.stops.firstWhere((s) => s.id == job.nextStopId);
  final practice = job.practice!; // every practice job has it
  // In real life: where the rider's phone says they are.
  final location = RiderLocation(
    lat: practice.standHere.lat,
    lon: practice.standHere.lon,
    capturedAt: DateTime.now().toUtc(),
  );
  await courier.arriveAtStop(
      stop.id, ArriveAtStopRequest(riderId: riderId, location: location));

  if (stop.kind == StopKind.pickup && stop.codeRequired) {
    // The rider shows this code to the sender, whose yes we play here. On a
    // real job the sender does that. Never print the code.
    await courier.getPickupCode(stop.id, riderId: riderId);
    await courier.playPracticeEvent(
        job.id,
        const PlayPracticeEventRequest(
            event: PracticeEvent.senderConfirmsPickup));
  } else {
    // At a drop-off the receiver tells the rider their code.
    await courier.completeStop(
      stop.id,
      CompleteStopRequest(
        riderId: riderId,
        location: location,
        code: stop.codeRequired ? practice.dropoffCode : null,
      ),
    );
  }
  print('${stop.kind} ${stop.position} done');
}
