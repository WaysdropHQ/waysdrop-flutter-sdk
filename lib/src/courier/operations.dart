// Made by tool/generate_courier.dart from the API contract. Do not edit:
// run `dart run tool/generate_courier.dart`.

part of 'client.dart';

/// The calls of the API, one for each operation, under its own name.
mixin _Operations {
  CourierHttp get _http;

  /// Check your key.
  ///
  /// Make this call first. It proves the key works and shows your company, what the key may do and the limits in force.
  ///
  /// **Permission:** none; any courier key.
  Future<CourierAccount> getCourierAccount({
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          const CourierCall(
            'getCourierAccount',
            'GET',
            '/me',
          ),
          objectOf(CourierAccount.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Requests your riders can take.
  ///
  /// Jobs waiting for an answer. Each is listed once, with the riders of yours who can take it (`offers`) and when each offer ends.
  ///
  /// Waysdrop chooses who is asked. A rider is asked only when they are `ACTIVE`, ride a vehicle that is `AVAILABLE`, keep job requests switched on in the app, and sent a position in the last 24 hours (`sendRiderLocations`). **An empty list usually means one of these is missing.**
  ///
  /// A request leaves the list when it is taken, declined, cancelled or out of time. Use the `job.requested` webhook to hear about new ones at once.
  ///
  /// **Permission:** `jobs:read`.
  ///
  /// **Errors to handle:** `INVALID_CURSOR`, `RIDER_NOT_FOUND`.
  CourierList<JobRequest> listJobRequests({
    String? riderId,
    int? limit,
    String? cursor,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) {
    final call = CourierCall('listJobRequests', 'GET', '/jobs/requests',
        query: {'riderId': riderId, 'limit': limit?.toString()});
    final options = CourierCallOptions(
        correlationId: correlationId, timeout: timeout, cancel: cancel);
    return CourierList(
        (cursor) =>
            _http.send(call.at(cursor), pageOf(JobRequest.fromJson), options),
        cursor);
  }

  /// Your jobs.
  ///
  /// Jobs your riders accepted, here or in the app: running ones by default, `state=PAST` for finished and cancelled ones.
  ///
  /// No customer details in lists. Call `getJob` for those.
  ///
  /// **Permission:** `jobs:read`.
  ///
  /// **Errors to handle:** `INVALID_CURSOR`, `RIDER_NOT_FOUND`.
  CourierList<Job> listJobs({
    JobStateFilter? state,
    String? riderId,
    int? limit,
    String? cursor,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) {
    final call = CourierCall('listJobs', 'GET', '/jobs', query: {
      'state': state,
      'riderId': riderId,
      'limit': limit?.toString()
    });
    final options = CourierCallOptions(
        correlationId: correlationId, timeout: timeout, cancel: cancel);
    return CourierList(
        (cursor) => _http.send(call.at(cursor), pageOf(Job.fromJson), options),
        cursor);
  }

  /// One job, with the address and contacts.
  ///
  /// The only call that gives the customer's address and contact, and only while your company has the job. When it is over they are hidden again.
  ///
  /// If the id is a request you have not accepted, `data.object` is `job_request` and there is only the area. The answer is never cached.
  ///
  /// **Permission:** `jobs:read`.
  ///
  /// **Errors to handle:** `JOB_NOT_FOUND`.
  Future<JobOrRequest> getJob(
    String jobId, {
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'getJob',
            'GET',
            '/jobs/${pathId(jobId)}',
          ),
          objectOf(JobOrRequest.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Accept a request.
  ///
  /// Takes the job for one rider from the request's `offers`. The first stop is then on the way; you don't need to call anything for that. It also ends that rider's other requests: when none of your other riders can take one, you get `job.request_closed` for it.
  ///
  /// Next: call `getJob` for the address and contacts, and tell the rider. If `status` is `PENDING_PAYMENT`, the customer still has to pay (usually within 20 minutes): don't send the rider yet, and wait for `job.assigned`. If nobody pays in time, the request opens again; the second time, the job is cancelled. The rider who accepted can't accept this job again, not even at a higher price. Another rider of yours can, while `getJob` lists them in `offers`. If it answers `JOB_NOT_FOUND`, none of your riders can.
  ///
  /// **Permission:** `jobs:respond`.
  ///
  /// **Errors to handle:** `ALREADY_ASSIGNED`, `OFFER_NOT_FOUND`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`.
  Future<AcceptJobResult> acceptJob(
    String jobId,
    AcceptJobRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'acceptJob',
            'POST',
            '/jobs/${pathId(jobId)}/accept',
            json: body.toJson(),
          ),
          objectOf(AcceptJobResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Decline a request.
  ///
  /// Ends the offers of the riders you name; your other riders keep theirs. A rider who declined is not asked again unless the price goes up. Declining twice is fine.
  ///
  /// If one of the riders has no offer and never had one, nobody is declined and you get `OFFER_NOT_FOUND`.
  ///
  /// **Permission:** `jobs:respond`.
  ///
  /// **Errors to handle:** `OFFER_NOT_FOUND`, `RIDER_NOT_FOUND`.
  Future<DeclineJobResult> declineJob(
    String jobId,
    DeclineJobRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'declineJob',
            'POST',
            '/jobs/${pathId(jobId)}/decline',
            json: body.toJson(),
          ),
          objectOf(DeclineJobResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Give the job to another of your riders.
  ///
  /// Only when you change your mind: `acceptJob` already chose the first rider. It works while the job is `PACKAGE_ASSIGNED`. After collection the riders hand it over in the app.
  ///
  /// The new rider must be free and able to take the job, with a position from the last 24 hours (`sendRiderLocations`), else `RIDER_NOT_ELIGIBLE` with `NO_LOCATION` or `LOCATION_STALE`. The old rider's pickup code stops working at once, so ask for a new one with `getPickupCode`. The customer is told who comes. Your pay stays the same.
  ///
  /// `JOB_RIDER_CHANGED` names the rider who has the job now in `details.riderId`. When the job changed during your call, `riderId` can be missing: read the job again.
  ///
  /// **Permission:** `jobs:respond`.
  ///
  /// **Errors to handle:** `JOB_ALREADY_COLLECTED`, `JOB_NOT_ACTIVE`, `JOB_NOT_FOUND`, `JOB_RIDER_CHANGED`, `ON_SORTING_ROUTE`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `TRANSFER_IN_PROGRESS`.
  Future<JobProgress> assignJob(
    String jobId,
    AssignJobRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'assignJob',
            'POST',
            '/jobs/${pathId(jobId)}/assign',
            json: body.toJson(),
          ),
          objectOf(JobProgress.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// The rider is on the way.
  ///
  /// You rarely need this. Waysdrop does it when a job is accepted and when a stop is finished, so the stop in `nextStopId` is normally `EN_ROUTE` already. Calling it then changes nothing and answers normally.
  ///
  /// Use it when the stop's `actions` contain `START`.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `ON_SORTING_ROUTE`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOP_NOT_FOUND`, `STOP_OUT_OF_ORDER`, `STOP_TRANSITION_CONFLICT`, `TRANSFER_IN_PROGRESS`.
  Future<StopActionResult> startStop(
    String stopId,
    StartStopRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'startStop',
            'POST',
            '/stops/${pathId(stopId)}/on-the-way',
            json: body.toJson(),
          ),
          objectOf(StopActionResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// The rider arrived.
  ///
  /// Send where the rider is now. They must be within 300 metres of the stop. If the phone is unsure, up to 100 metres of `accuracyM` count in their favour. Calling it again when they already arrived is fine.
  ///
  /// Next: at a pickup, `getPickupCode`. At a drop-off, `completeStop`.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `ON_SORTING_ROUTE`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOPS_INVALID_INPUT`, `STOP_NOT_FOUND`, `STOP_OUT_OF_ORDER`, `STOP_TRANSITION_CONFLICT`, `TOO_FAR_FROM_STOP`, `TRANSFER_IN_PROGRESS`.
  Future<StopActionResult> arriveAtStop(
    String stopId,
    ArriveAtStopRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'arriveAtStop',
            'POST',
            '/stops/${pathId(stopId)}/arrive',
            json: body.toJson(),
          ),
          objectOf(StopActionResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// The code the rider shows at a pickup.
  ///
  /// At a pickup the **rider shows** a code, and the person handing over scans or types it on their side. That finishes the pickup. You send nothing: wait for the `job.changed` webhook, or read `listJobs` every 5 seconds until the stop is `COMPLETED` (one read covers all your running jobs). Don't loop on `getJob`: each read with customer details counts against `jobDetailReadsPerDay`. In a practice job, play `sender_confirms_pickup`.
  ///
  /// Show it on that rider's screen only. Don't store it, log it or send it to the sender. The answer is never cached. The first call may also send the pickup contact their link to confirm.
  ///
  /// A stop that is not a pickup is `STOP_NOT_FOUND`.
  ///
  /// A job on a sorting route has no code here: `QR_NOT_COLLECTABLE` with reason `NOT_READY`. Waiting doesn't change that. `getJob` shows `appOnly: SORTING_ROUTE`, and the rider runs the job in the Waysdrop app.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `QR_NOT_COLLECTABLE`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOP_NOT_FOUND`.
  Future<PickupCode> getPickupCode(
    String stopId, {
    required String riderId,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'getPickupCode',
            'GET',
            '/stops/${pathId(stopId)}/pickup-code',
            query: {'riderId': riderId},
          ),
          objectOf(PickupCode.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Upload a photo or signature.
  ///
  /// One image for one stop, as `multipart/form-data`. Then send its `id` in `proofIds` of `completeStop`, within 24 hours. It works once, for that stop and rider.
  ///
  /// The image is private, and place data inside the file is removed. Up to 5 unused proofs per stop.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `PROOF_LIMIT_REACHED`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOP_NOT_FOUND`, `UPLOAD_HEIC_UNSUPPORTED`, `UPLOAD_NOT_AN_IMAGE`, `UPLOAD_TOO_LARGE`.
  Future<Proof> uploadProof(
    UploadProofRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'uploadProof',
            'POST',
            '/proofs',
            fields: body.toFields(),
            file: body.file,
          ),
          objectOf(Proof.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Finish a stop.
  ///
  /// **At a drop-off or return:** with `codeRequired: true`, ask the receiver for their 4-digit code and send it in `code`. A photo, signature and the receiver's name can go with it; they never replace the code. With `codeRequired: false`, send no code.
  ///
  /// **At a pickup:** with `codeRequired: true` you don't call this; the sender confirms the rider's code (`getPickupCode`). Only if nobody there can, send one `PHOTO` proof and `photoFallback`: the pickup goes ahead and Waysdrop staff look at it later. With `codeRequired: false`, call this with just the location.
  ///
  /// The rider must be at the stop, as for `arriveAtStop`. Wrong codes are counted per stop, here and in the app together: after 5 the stop is locked for a while and the receiver gets a new code. Finishing a finished stop is fine.
  ///
  /// Next: `job.nextStopId`. Null means the job is over.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `CODE_INVALID`, `CODE_LOCKED`, `CODE_UNAVAILABLE`, `COLLECTION_CONFIRM_REQUIRED`, `ON_SORTING_ROUTE`, `POD_UNPAID`, `PROOF_NOT_FOUND`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOPS_INVALID_INPUT`, `STOP_NOT_FOUND`, `STOP_OUT_OF_ORDER`, `STOP_TRANSITION_CONFLICT`, `TOO_FAR_FROM_STOP`, `TRANSFER_IN_PROGRESS`.
  Future<StopActionResult> completeStop(
    String stopId,
    CompleteStopRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'completeStop',
            'POST',
            '/stops/${pathId(stopId)}/complete',
            json: body.toJson(),
          ),
          objectOf(StopActionResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// The stop could not be done.
  ///
  /// **At a drop-off** the rider must have arrived, still be there and have waited 5 minutes (no wait for `UNSAFE`). The location you send must be under 2 minutes old. `details.refusal` (`StopFailRefusal`) says what is missing.
  ///
  /// **At a pickup** the rider can report it before or after arriving; `RECIPIENT_UNREACHABLE` only after.
  ///
  /// **A last wait of 10 minutes** starts for `RECIPIENT_UNREACHABLE`, and for a pickup where the rider had arrived (except `UNSAFE`). The stop then has `graceEndsAt` (see `getJob`), and stays `ARRIVED`. Until that time it can still be completed; after it, it fails by itself and you get `job.changed`. Reporting it again during the wait is `STOP_TRANSITION_CONFLICT` with `details.graceEndsAt`.
  ///
  /// A failed drop-off adds a `RETURN` stop: take the goods back. A failed pickup skips the drop-offs that needed it, and ends the job (`CANCELLED`) when nothing is left. A return can't fail: contact support.
  ///
  /// **Pay for a failed stop.** The trip can still earn pay: to a failed pickup, and to a failed drop-off and back. If only your API calls said where the rider was, and the rider's own Waysdrop app did not, staff check the trip before we pay it. We can also check other trips to a pickup. While they check, `tripPay` is null and `tripPayReview` is:
  /// ```
  /// { "status": "UNDER_REVIEW", "amount": { "amountMinor": "50000", "currency": "NGN" } }
  /// ```
  /// You see it in this answer when the stop fails at once, and always on the stop in `getJob`, also after the job is over. You need to do nothing: `job.changed` comes when it is `APPROVED` (paid, and `tripPay` is filled in) or `REJECTED` (not paid). This check is not needed when the rider had the Waysdrop app open at the stop, both on arriving and when it failed.
  ///
  /// A failed drop-off that waits still adds its `RETURN` stop at once: take the goods back as usual. Until staff approve, the job's `pay` leaves out the whole trip to that drop-off and back. A job that ends first is paid without it, and an approval pays it on its own.
  ///
  /// **Permission:** `jobs:run`.
  ///
  /// **Errors to handle:** `ON_SORTING_ROUTE`, `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `STOPS_INVALID_INPUT`, `STOP_NOT_FOUND`, `STOP_OUT_OF_ORDER`, `STOP_TRANSITION_CONFLICT`, `TOO_FAR_FROM_STOP`, `TRANSFER_IN_PROGRESS`.
  Future<StopActionResult> failStop(
    String stopId,
    FailStopRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'failStop',
            'POST',
            '/stops/${pathId(stopId)}/fail',
            json: body.toJson(),
          ),
          objectOf(StopActionResult.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Make a practice job.
  ///
  /// Makes a request that the two invented riders can take, and your own practice riders who are ready (see Riders in practice). It rings nobody and moves no money. Next: `listJobRequests`.
  ///
  /// 50 a day. Practice jobs are deleted after 7 days.
  ///
  /// **Permission:** `jobs:respond`.
  ///
  /// **Errors to handle:** `TEST_KEY_REQUIRED`.
  Future<JobProgress> createPracticeJob(
    CreatePracticeJobRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'createPracticeJob',
            'POST',
            '/practice/jobs',
            json: body.toJson(),
          ),
          objectOf(JobProgress.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Play the other side.
  ///
  /// Does what a sender, receiver, customer or another courier would do. Then see the answers and webhooks your system gets.
  ///
  /// **Permission:** `jobs:respond`.
  ///
  /// **Errors to handle:** `JOB_NOT_FOUND`, `PRACTICE_EVENT_NOT_POSSIBLE`, `TEST_KEY_REQUIRED`.
  Future<JobProgress> playPracticeEvent(
    String jobId,
    PlayPracticeEventRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'playPracticeEvent',
            'POST',
            '/practice/jobs/${pathId(jobId)}/events',
            json: body.toJson(),
          ),
          objectOf(JobProgress.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// See your practice events.
  ///
  /// The same bodies a webhook address gets, so you can learn them before you have one. They cover practice jobs, riders and vehicles of the last 7 days.
  ///
  /// **Permission:** `jobs:read`.
  ///
  /// **Errors to handle:** `TEST_KEY_REQUIRED`.
  Future<PracticeEventList> listPracticeEvents({
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          const CourierCall(
            'listPracticeEvents',
            'GET',
            '/practice/events',
          ),
          objectOf(PracticeEventList.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Your riders.
  ///
  /// Active riders by default, the owner included. Use `status=PENDING` for open invitations.
  ///
  /// **Permission:** `riders:manage`.
  ///
  /// **Errors to handle:** `INVALID_CURSOR`.
  CourierList<Rider> listRiders({
    RiderStatusFilter? status,
    int? limit,
    String? cursor,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) {
    final call = CourierCall('listRiders', 'GET', '/riders',
        query: {'status': status, 'limit': limit?.toString()});
    final options = CourierCallOptions(
        correlationId: correlationId, timeout: timeout, cancel: cancel);
    return CourierList(
        (cursor) =>
            _http.send(call.at(cursor), pageOf(Rider.fromJson), options),
        cursor);
  }

  /// Invite a rider.
  ///
  /// The rider must accept in the Waysdrop app within 7 days. Until then `id` is null and they get no jobs.
  ///
  /// They need a Waysdrop courier profile, a verified identity, the invited phone or email verified, and no vehicle of their own. If they have no account yet, ask them to make one with that phone or email. `rider.updated` tells you their answer: match it by `invitationId`.
  ///
  /// `notice` says whether we tell them. If not, tell them yourself. It never tells whether the phone or email has a Waysdrop account.
  ///
  /// Inviting the same phone or email again replaces the earlier invitation. Riders get the normal rider permissions; only the owner can change those, in Waysdrop.
  ///
  /// **Permission:** `riders:manage`.
  ///
  /// **Errors to handle:** `RIDER_ALREADY_ON_TEAM`, `RIDER_CONTACT_REQUIRED`, `RIDER_IS_OWNER`.
  Future<InvitedRider> inviteRider(
    InviteRiderRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'inviteRider',
            'POST',
            '/riders',
            json: body.toJson(),
          ),
          objectOf(InvitedRider.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// One rider.
  ///
  /// By rider id, or by `invitationId`: before they accept you get the open invitation, after it the rider, with their `id`.
  ///
  /// **Permission:** `riders:manage`.
  ///
  /// **Errors to handle:** `RIDER_NOT_FOUND`.
  Future<Rider> getRider(
    String riderId, {
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'getRider',
            'GET',
            '/riders/${pathId(riderId)}',
          ),
          objectOf(Rider.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Change a rider's job title.
  ///
  /// Only the title can change. Name, phone and photo belong to the rider. To give them a vehicle, use `updateVehicle`. An invitation cannot be changed: send a new one.
  ///
  /// **Permission:** `riders:manage`.
  ///
  /// **Errors to handle:** `RIDER_IS_OWNER`, `RIDER_NOT_FOUND`.
  Future<Rider> updateRider(
    String riderId,
    UpdateRiderRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'updateRider',
            'PATCH',
            '/riders/${pathId(riderId)}',
            json: body.toJson(),
          ),
          objectOf(Rider.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Remove a rider or withdraw an invitation.
  ///
  /// Their vehicle becomes free. Past jobs stay in your lists. To withdraw an invitation, send its `invitationId`.
  ///
  /// **Permission:** `riders:manage`.
  ///
  /// **Errors to handle:** `RIDER_HAS_ACTIVE_JOB`, `RIDER_IS_OWNER`, `RIDER_NOT_FOUND`.
  Future<RemovedRider> removeRider(
    String riderId, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'removeRider',
            'DELETE',
            '/riders/${pathId(riderId)}',
          ),
          objectOf(RemovedRider.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Send your riders' positions.
  ///
  /// Up to 100 riders in one call. Send about every 10 seconds for a rider on a job, and every minute for a free one. Without positions your riders get no requests, so send them even when nobody has a job.
  ///
  /// Each entry is judged alone, so one bad rider does not stop the others. Send what the phone measured and never make a position up.
  ///
  /// The rider's own phone wins: if their Waysdrop app sent a position in the last 60 seconds, yours is not used (`PHONE_USED`). That is normal; keep sending. No `Idempotency-Key` here: sending a position twice does no harm.
  ///
  /// **Permission:** `location:write`.
  Future<RiderLocationsResult> sendRiderLocations(
    RiderLocationsRequest body, {
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'sendRiderLocations',
            'POST',
            '/riders/locations',
            json: body.toJson(),
            keyed: false,
          ),
          objectOf(RiderLocationsResult.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Your vehicles.
  ///
  /// Every vehicle of your company, with who rides it.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `INVALID_CURSOR`, `RIDER_NOT_FOUND`.
  CourierList<Vehicle> listVehicles({
    String? riderId,
    int? limit,
    String? cursor,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) {
    final call = CourierCall('listVehicles', 'GET', '/vehicles',
        query: {'riderId': riderId, 'limit': limit?.toString()});
    final options = CourierCallOptions(
        correlationId: correlationId, timeout: timeout, cancel: cancel);
    return CourierList(
        (cursor) =>
            _http.send(call.at(cursor), pageOf(Vehicle.fromJson), options),
        cursor);
  }

  /// Add a vehicle.
  ///
  /// 1. `listVehicleTypes` for the type's id.
  /// 2. `uploadVehiclePhoto` for the `imageUrl`.
  /// 3. Call this. The vehicle is ready at once, as in the app.
  /// 4. Give it to a rider with `updateVehicle`. With `status: AVAILABLE` it can get jobs straight away.
  ///
  /// Waysdrop staff can block a vehicle later: `approval` is then `UNVERIFIED`, and it gets no new jobs until they allow it again.
  ///
  /// Papers (insurance, licences) are added in the app for now.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `VEHICLE_ALREADY_EXISTS`, `VEHICLE_PHOTO_NOT_FOUND`, `VEHICLE_TYPE_NOT_FOUND`.
  Future<Vehicle> addVehicle(
    AddVehicleRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'addVehicle',
            'POST',
            '/vehicles',
            json: body.toJson(),
          ),
          objectOf(Vehicle.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// The kinds of vehicle.
  ///
  /// The list seldom changes, so you can keep it for a day.
  ///
  /// **Permission:** `vehicles:manage`.
  Future<VehicleTypeList> listVehicleTypes({
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          const CourierCall(
            'listVehicleTypes',
            'GET',
            '/vehicle-types',
          ),
          objectOf(VehicleTypeList.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Upload a photo of a vehicle.
  ///
  /// One photo, as `multipart/form-data`. Use the answer in `addVehicle` or `updateVehicle`. This photo is public: no people or papers in it.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `UPLOAD_HEIC_UNSUPPORTED`, `UPLOAD_NOT_AN_IMAGE`, `UPLOAD_TOO_LARGE`.
  Future<VehiclePhoto> uploadVehiclePhoto(
    UploadVehiclePhotoRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'uploadVehiclePhoto',
            'POST',
            '/vehicle-photos',
            fields: body.toFields(),
            file: body.file,
          ),
          objectOf(VehiclePhoto.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// One vehicle.
  ///
  /// A vehicle of your company.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `VEHICLE_NOT_FOUND`.
  Future<Vehicle> getVehicle(
    String vehicleId, {
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'getVehicle',
            'GET',
            '/vehicles/${pathId(vehicleId)}',
          ),
          objectOf(Vehicle.fromJson),
          CourierCallOptions(
              correlationId: correlationId, timeout: timeout, cancel: cancel));

  /// Change a vehicle or its rider.
  ///
  /// Send only what changes. `riderId` gives it to a rider, null takes it back. Its rider and status can't change while it is on a job. The type can't change: remove it and add the right one. The change counts at once.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `RIDER_NOT_ELIGIBLE`, `RIDER_NOT_FOUND`, `VEHICLE_ALREADY_EXISTS`, `VEHICLE_NOT_FOUND`, `VEHICLE_ON_ACTIVE_JOB`, `VEHICLE_PHOTO_NOT_FOUND`.
  Future<Vehicle> updateVehicle(
    String vehicleId,
    UpdateVehicleRequest body, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'updateVehicle',
            'PATCH',
            '/vehicles/${pathId(vehicleId)}',
            json: body.toJson(),
          ),
          objectOf(Vehicle.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));

  /// Remove a vehicle.
  ///
  /// Its rider gets no more jobs with it. Past jobs stay.
  ///
  /// **Permission:** `vehicles:manage`.
  ///
  /// **Errors to handle:** `VEHICLE_NOT_FOUND`, `VEHICLE_ON_ACTIVE_JOB`.
  Future<RemovedVehicle> removeVehicle(
    String vehicleId, {
    String? idempotencyKey,
    String? correlationId,
    Duration? timeout,
    CourierCancelToken? cancel,
  }) async =>
      _http.send(
          CourierCall(
            'removeVehicle',
            'DELETE',
            '/vehicles/${pathId(vehicleId)}',
          ),
          objectOf(RemovedVehicle.fromJson),
          CourierCallOptions(
              idempotencyKey: idempotencyKey,
              correlationId: correlationId,
              timeout: timeout,
              cancel: cancel));
}
