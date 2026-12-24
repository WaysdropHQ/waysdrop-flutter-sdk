// Made by tool/generate_courier.dart from the API contract. Do not edit:
// run `dart run tool/generate_courier.dart`.
// ignore_for_file: prefer_const_constructors

/// Every operation, called with the values of the contract's examples.
library;

import 'package:waysdrop/courier.dart';

/// The bytes sent as every file.
const courierImage = [137, 80, 78, 71, 13, 10, 26, 10];

final courierExampleCalls =
    <String, Future<Object> Function(CourierClient courier)>{
  'getCourierAccount': (courier) => courier.getCourierAccount(),
  'listJobRequests': (courier) => courier
      .listJobRequests(
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          limit: 20,
          cursor: 'eyJ2IjoiMjAyNi0xMi0yNCJ9')
      .page(),
  'listJobs': (courier) => courier
      .listJobs(
          state: JobStateFilter.active,
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          limit: 20,
          cursor: 'eyJ2IjoiMjAyNi0xMi0yNCJ9')
      .page(),
  'getJob': (courier) => courier.getJob('0193b2f4-0000-7000-8000-00000000d001'),
  'acceptJob': (courier) => courier.acceptJob(
      '0193b2f4-0000-7000-8000-00000000d001',
      AcceptJobRequest(riderId: '0193b2f4-0000-7000-8000-00000000a101')),
  'declineJob': (courier) => courier.declineJob(
      '0193b2f4-0000-7000-8000-00000000d001',
      DeclineJobRequest(
          riderIds: ['0193b2f4-0000-7000-8000-00000000a101'],
          reason: DeclineReason.notAvailable)),
  'assignJob': (courier) => courier.assignJob(
      '0193b2f4-0000-7000-8000-00000000d001',
      AssignJobRequest(
          riderId: '0193b2f4-0000-7000-8000-00000000a102',
          expectedRiderId: '0193b2f4-0000-7000-8000-00000000a101')),
  'startStop': (courier) => courier.startStop(
      '0193b2f4-0000-7000-8000-00000000c001',
      StartStopRequest(riderId: '0193b2f4-0000-7000-8000-00000000a101')),
  'arriveAtStop': (courier) => courier.arriveAtStop(
      '0193b2f4-0000-7000-8000-00000000c001',
      ArriveAtStopRequest(
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          location: RiderLocation(
              lat: 6.6018,
              lon: 3.3515,
              accuracyM: 12,
              capturedAt: DateTime.parse('2026-12-24T09:19:58.000Z'),
              mocked: false))),
  'getPickupCode': (courier) => courier.getPickupCode(
      '0193b2f4-0000-7000-8000-00000000c001',
      riderId: '0193b2f4-0000-7000-8000-00000000a101'),
  'uploadProof': (courier) => courier.uploadProof(UploadProofRequest(
      riderId: '0193b2f4-0000-7000-8000-00000000a101',
      stopId: '0193b2f4-0000-7000-8000-00000000c002',
      kind: ProofKind.photo,
      file: CourierFile.bytes(courierImage))),
  'completeStop': (courier) => courier.completeStop(
      '0193b2f4-0000-7000-8000-00000000c001',
      CompleteStopRequest(
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          location: RiderLocation(
              lat: 6.5095,
              lon: 3.3711,
              accuracyM: 12,
              capturedAt: DateTime.parse('2026-12-24T10:19:58.000Z'),
              mocked: false),
          code: '1234',
          proofIds: ['0193b2f4-0000-7000-8000-00000000f001'],
          receiverName: 'Bola Example')),
  'failStop': (courier) => courier.failStop(
      '0193b2f4-0000-7000-8000-00000000c001',
      FailStopRequest(
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          location: RiderLocation(
              lat: 6.5095,
              lon: 3.3711,
              accuracyM: 12,
              capturedAt: DateTime.parse('2026-12-24T10:19:58.000Z'),
              mocked: false),
          reason: StopFailReason.recipientUnreachable,
          note: 'No answer after three calls')),
  'createPracticeJob': (courier) => courier.createPracticeJob(
      CreatePracticeJobRequest(scenario: PracticeScenario.simple)),
  'playPracticeEvent': (courier) => courier.playPracticeEvent(
      '0193b2f4-0000-7000-8000-00000000d001',
      PlayPracticeEventRequest(event: PracticeEvent.senderConfirmsPickup)),
  'listPracticeEvents': (courier) => courier.listPracticeEvents(),
  'listRiders': (courier) => courier
      .listRiders(
          status: RiderStatusFilter.active,
          limit: 20,
          cursor: 'eyJ2IjoiMjAyNi0xMi0yNCJ9')
      .page(),
  'inviteRider': (courier) => courier.inviteRider(InviteRiderRequest(
      name: 'Tunde Example', phone: '+2348000000002', title: 'Rider')),
  'getRider': (courier) =>
      courier.getRider('0193b2f4-0000-7000-8000-00000000a101'),
  'updateRider': (courier) => courier.updateRider(
      '0193b2f4-0000-7000-8000-00000000a101',
      UpdateRiderRequest(title: 'Senior rider')),
  'removeRider': (courier) =>
      courier.removeRider('0193b2f4-0000-7000-8000-00000000a101'),
  'sendRiderLocations': (courier) =>
      courier.sendRiderLocations(RiderLocationsRequest(locations: [
        RiderLocationEntry(
            riderId: '0193b2f4-0000-7000-8000-00000000a101',
            lat: 6.6018,
            lon: 3.3515,
            accuracyM: 12,
            capturedAt: DateTime.parse('2026-12-24T09:19:58.000Z'),
            mocked: false)
      ])),
  'listVehicles': (courier) => courier
      .listVehicles(
          riderId: '0193b2f4-0000-7000-8000-00000000a101',
          limit: 20,
          cursor: 'eyJ2IjoiMjAyNi0xMi0yNCJ9')
      .page(),
  'addVehicle': (courier) => courier.addVehicle(AddVehicleRequest(
      typeId: '0193b2f4-0000-7000-8000-00000000b001',
      registrationNumber: 'LAG-123-XY',
      make: 'Bajaj',
      model: 'Boxer 150',
      year: '2023',
      colour: 'Red',
      imageUrl: 'https://cdn.waysdrop.com/example/vehicle.webp',
      status: VehicleStatus.available)),
  'listVehicleTypes': (courier) => courier.listVehicleTypes(),
  'uploadVehiclePhoto': (courier) => courier.uploadVehiclePhoto(
      UploadVehiclePhotoRequest(file: CourierFile.bytes(courierImage))),
  'getVehicle': (courier) =>
      courier.getVehicle('0193b2f4-0000-7000-8000-00000000b201'),
  'updateVehicle': (courier) => courier.updateVehicle(
      '0193b2f4-0000-7000-8000-00000000b201',
      UpdateVehicleRequest(riderId: '0193b2f4-0000-7000-8000-00000000a101')),
  'removeVehicle': (courier) =>
      courier.removeVehicle('0193b2f4-0000-7000-8000-00000000b201'),
};
