// Made by tool/generate_courier.dart from the API contract. Do not edit:
// run `dart run tool/generate_courier.dart`.

import '../multi_stop.dart' show MoneyWire;
import 'files.dart';
import 'json_read.dart';

/// Every error code by name, to compare with `CourierError.code`:
/// `if (e.code == CourierErrorCode.codeInvalid)`. New codes can appear: fall back on `CourierError.statusCode`.
abstract final class CourierErrorCode {
  /// 409. Someone else was first.
  ///
  /// Drop the request. With `details.reason`: `PAYMENT_PENDING` means another courier accepted and the customer is paying, so it may open again; `UNPAID` means the request changed, so read it again. Null: it is gone.
  static const alreadyAssigned = 'ALREADY_ASSIGNED';

  /// 401. The key is past its end date.
  ///
  /// Make a new one.
  static const apiKeyExpired = 'API_KEY_EXPIRED';

  /// 401. We do not know this key.
  ///
  /// Check it, or make a new one.
  static const apiKeyInvalid = 'API_KEY_INVALID';

  /// 401. The key was in the web address, where servers and browsers save it.
  ///
  /// Replace the key, then send the new one in the header.
  static const apiKeyInUrl = 'API_KEY_IN_URL';

  /// 403. The call came from an address that is not on the key's list.
  ///
  /// The owner adds the address, or removes the list.
  static const apiKeyIpNotAllowed = 'API_KEY_IP_NOT_ALLOWED';

  /// 401. This is not a whole key: cut short, or with a space in it.
  ///
  /// Copy it again. `details` has both lengths.
  static const apiKeyMalformed = 'API_KEY_MALFORMED';

  /// 401. No key was sent.
  ///
  /// Send it in the `api-key` header.
  static const apiKeyMissing = 'API_KEY_MISSING';

  /// 401. The key was switched off for good.
  ///
  /// Make a new one.
  static const apiKeyRevoked = 'API_KEY_REVOKED';

  /// 403. The key lacks the permission named in `x-scope`.
  ///
  /// Ask the owner to add `details.scope` to the key on the courier website, under API.
  static const apiKeyScopeRequired = 'API_KEY_SCOPE_REQUIRED';

  /// 401. The key was made for another Waysdrop system.
  ///
  /// Check the address and the key.
  static const apiKeyWrongEnvironment = 'API_KEY_WRONG_ENVIRONMENT';

  /// 401. The key was sent in `Authorization`.
  ///
  /// Move it to the `api-key` header.
  static const apiKeyWrongHeader = 'API_KEY_WRONG_HEADER';

  /// 401. This is a merchant key (`wsp_`).
  ///
  /// Make a courier key on the courier website.
  static const apiKeyWrongType = 'API_KEY_WRONG_TYPE';

  /// 422. The code is missing or wrong.
  ///
  /// Ask the receiver again. `details.attemptsLeft` tries are left (null when no code was sent).
  static const codeInvalid = 'CODE_INVALID';

  /// 423. Too many wrong codes for this stop.
  ///
  /// Wait `details.retryAfterSeconds` seconds, then ask the receiver for their newest code.
  static const codeLocked = 'CODE_LOCKED';

  /// 409. The receiver had no working code, so a new one was just sent.
  ///
  /// Ask the receiver for the new code and send it. Don't send the same code again.
  static const codeUnavailable = 'CODE_UNAVAILABLE';

  /// 409. This pickup is finished by the sender confirming the rider's code, not by this call.
  ///
  /// Show the code from `getPickupCode`, or send `photoFallback` if nobody can confirm.
  static const collectionConfirmRequired = 'COLLECTION_CONFIRM_REQUIRED';

  /// 403. The company is paused, suspended, closed or, for a live key, no longer verified.
  ///
  /// The owner must contact Waysdrop support.
  static const companyNotActive = 'COMPANY_NOT_ACTIVE';

  /// 400. The `Idempotency-Key` has a wrong format.
  ///
  /// Use 1 to 255 letters, digits, `_`, `.`, `:` or `-`. A UUID is best.
  static const idempotencyKeyInvalid = 'IDEMPOTENCY_KEY_INVALID';

  /// 400. The `Idempotency-Key` header is missing.
  ///
  /// Add it, with a new value for each action.
  static const idempotencyKeyRequired = 'IDEMPOTENCY_KEY_REQUIRED';

  /// 409. This key was used for a different request.
  ///
  /// Use a new key for a new action.
  static const idempotencyKeyReused = 'IDEMPOTENCY_KEY_REUSED';

  /// 409. The first call with this key is still running.
  ///
  /// Wait for `Retry-After`, then send the same request with the same key.
  static const idempotencyRequestInProgress = 'IDEMPOTENCY_REQUEST_IN_PROGRESS';

  /// 409. The action was done, but its answer was not kept.
  ///
  /// Read the job, rider or vehicle. Do not send the action again.
  static const idempotencyResponseUnavailable =
      'IDEMPOTENCY_RESPONSE_UNAVAILABLE';

  /// 500. Something broke on our side.
  ///
  /// Try again with the same `Idempotency-Key`, more slowly each time. If it stays, send us the `correlationId`.
  static const internalError = 'INTERNAL_ERROR';

  /// 400. The `cursor` is not one we gave for this list.
  ///
  /// Start again without a cursor.
  static const invalidCursor = 'INVALID_CURSOR';

  /// 409. A package was already collected.
  ///
  /// The riders hand the job over in the Waysdrop app.
  static const jobAlreadyCollected = 'JOB_ALREADY_COLLECTED';

  /// 409. The job is over.
  ///
  /// Nothing to do.
  static const jobNotActive = 'JOB_NOT_ACTIVE';

  /// 404. No request or job of yours has this id.
  ///
  /// Check the id. The request may have ended, or the job may have left your company.
  static const jobNotFound = 'JOB_NOT_FOUND';

  /// 409. Another rider has the job now.
  ///
  /// Read the job, then decide again. `details.riderId` has it now.
  static const jobRiderChanged = 'JOB_RIDER_CHANGED';

  /// 404. This rider has no open offer on the job.
  ///
  /// Read the request again: another rider may have one. `details.reason` can be `COURIER_BUSY` (has a job) or `COURIER_UNAVAILABLE` (cannot take jobs now).
  static const offerNotFound = 'OFFER_NOT_FOUND';

  /// 409. The job goes through a sorting centre.
  ///
  /// Run it in the Waysdrop app.
  static const onSortingRoute = 'ON_SORTING_ROUTE';

  /// 409. The receiver has not paid yet.
  ///
  /// Ask them to pay with their own link. Try again when `collect.status` is `PAID`.
  static const podUnpaid = 'POD_UNPAID';

  /// 409. This cannot happen to the practice job in its current state.
  ///
  /// Read the job, then choose an event that fits.
  static const practiceEventNotPossible = 'PRACTICE_EVENT_NOT_POSSIBLE';

  /// 409. This stop already has 5 unused proofs.
  ///
  /// Use the ones you have, or wait until they expire.
  static const proofLimitReached = 'PROOF_LIMIT_REACHED';

  /// 404. A proof is unknown, used, older than 24 hours, or for another stop or rider.
  ///
  /// Upload it again with `uploadProof`.
  static const proofNotFound = 'PROOF_NOT_FOUND';

  /// 409. There is no code to show now.
  ///
  /// See `details.reason`: `NOT_ARRIVED` (arrive first), `NOT_READY` (wait), `ALREADY_COLLECTED` or `FINISHED` (read the job), `NO_PROOF_NEEDED` (call `completeStop`).
  static const qrNotCollectable = 'QR_NOT_COLLECTABLE';

  /// 429. Too many calls. `details.limit` names the limit.
  ///
  /// Wait `Retry-After` seconds, then double the wait each time it happens again.
  static const rateLimited = 'RATE_LIMITED';

  /// 409. This rider is already on your team.
  ///
  /// Find them with `listRiders`.
  static const riderAlreadyOnTeam = 'RIDER_ALREADY_ON_TEAM';

  /// 400. No `phone` or `email` was sent.
  ///
  /// Send at least one.
  static const riderContactRequired = 'RIDER_CONTACT_REQUIRED';

  /// 409. The rider has a job.
  ///
  /// Finish it, or move it with `assignJob`, then try again.
  static const riderHasActiveJob = 'RIDER_HAS_ACTIVE_JOB';

  /// 409. This is the company owner.
  ///
  /// The owner cannot be invited, changed or removed.
  static const riderIsOwner = 'RIDER_IS_OWNER';

  /// 422. This rider cannot take the job or vehicle.
  ///
  /// See `details.reason` (`RiderIneligibleReason`) and fix it, or choose another rider.
  static const riderNotEligible = 'RIDER_NOT_ELIGIBLE';

  /// 404. No rider of yours has this id.
  ///
  /// Use an `id` from `listRiders`. An invited rider has none until they accept.
  static const riderNotFound = 'RIDER_NOT_FOUND';

  /// 403. The call came from a web page, where anyone can copy the key.
  ///
  /// Call from your server, and replace this key.
  static const secretKeyInBrowser = 'SECRET_KEY_IN_BROWSER';

  /// 503. We cannot take this call right now. Reads often still work; in maintenance nothing does.
  ///
  /// Wait `Retry-After` seconds, then send the same request again (with the same `Idempotency-Key`, on the calls that take one). Nothing was done.
  static const serviceBusy = 'SERVICE_BUSY';

  /// 400. A value cannot be used here, for example an old `location.capturedAt`, or a `code` at a pickup.
  ///
  /// Fix the field in `details.field`.
  static const stopsInvalidInput = 'STOPS_INVALID_INPUT';

  /// 404. No such stop, or this rider does not have its job.
  ///
  /// Read the job: check `riderId` and the stop ids.
  static const stopNotFound = 'STOP_NOT_FOUND';

  /// 409. Another stop comes first.
  ///
  /// Work on the job's `nextStopId`.
  static const stopOutOfOrder = 'STOP_OUT_OF_ORDER';

  /// 409. The stop cannot do this in its current state.
  ///
  /// Read the job and look at the `actions` of the stop. `details.refusal`, `details.canFailAt` or `details.graceEndsAt` can say more.
  static const stopTransitionConflict = 'STOP_TRANSITION_CONFLICT';

  /// 403. Practice calls need a test key.
  ///
  /// Use a key that starts with `wsc_test_`.
  static const testKeyRequired = 'TEST_KEY_REQUIRED';

  /// 422. The rider is not at the stop, as far as we can tell.
  ///
  /// Send a fresh location when they are within 300 m. `details.reason`: `TOO_FAR` (`details.distanceM` says how far), or `NOT_USED` (we could not trust this location).
  static const tooFarFromStop = 'TOO_FAR_FROM_STOP';

  /// 409. The riders are handing the job over in the app.
  ///
  /// Wait until they finish or cancel it.
  static const transferInProgress = 'TRANSFER_IN_PROGRESS';

  /// 415. HEIC photos are not accepted.
  ///
  /// Convert the photo to JPG and send it again.
  static const uploadHeicUnsupported = 'UPLOAD_HEIC_UNSUPPORTED';

  /// 415. The file is not a JPG, PNG, WebP or AVIF image.
  ///
  /// Send a different file.
  static const uploadNotAnImage = 'UPLOAD_NOT_AN_IMAGE';

  /// 413. The file is over 9 MB.
  ///
  /// Make it smaller and send it again.
  static const uploadTooLarge = 'UPLOAD_TOO_LARGE';

  /// 400. The request has a missing, wrong or unknown field.
  ///
  /// Fix each field listed in `details.errors`.
  static const validationFailed = 'VALIDATION_FAILED';

  /// 409. A vehicle with this registration number or VIN is already on Waysdrop.
  ///
  /// Look for it with `listVehicles`. If it is not yours, contact support.
  static const vehicleAlreadyExists = 'VEHICLE_ALREADY_EXISTS';

  /// 404. No vehicle of yours has this id.
  ///
  /// Use an `id` from `listVehicles`.
  static const vehicleNotFound = 'VEHICLE_NOT_FOUND';

  /// 409. The vehicle is on a job.
  ///
  /// Try again when the job is over, or move the job first.
  static const vehicleOnActiveJob = 'VEHICLE_ON_ACTIVE_JOB';

  /// 422. `imageUrl` is not an address we gave you.
  ///
  /// Upload the photo with `uploadVehiclePhoto` and use its `imageUrl`.
  static const vehiclePhotoNotFound = 'VEHICLE_PHOTO_NOT_FOUND';

  /// 404. Unknown `typeId`.
  ///
  /// Take one from `listVehicleTypes`.
  static const vehicleTypeNotFound = 'VEHICLE_TYPE_NOT_FOUND';

  /// Made by the SDK: there was no answer.
  static const connectionFailed = 'CONNECTION_FAILED';

  /// Made by the SDK: no answer in time.
  static const requestTimedOut = 'REQUEST_TIMED_OUT';

  /// Made by the SDK: the answer is not from the courier API.
  static const unexpectedResponse = 'UNEXPECTED_RESPONSE';
}

/// Every `details.code` of the Courier API with its HTTP status, what it means and what to do.
const courierErrorCodes =
    <String, ({int status, String meaning, String nextStep})>{
  'ALREADY_ASSIGNED': (
    status: 409,
    meaning: 'Someone else was first.',
    nextStep:
        'Drop the request. With `details.reason`: `PAYMENT_PENDING` means another courier accepted and the customer is paying, so it may open again; `UNPAID` means the request changed, so read it again. Null: it is gone.',
  ),
  'API_KEY_EXPIRED': (
    status: 401,
    meaning: 'The key is past its end date.',
    nextStep: 'Make a new one.',
  ),
  'API_KEY_INVALID': (
    status: 401,
    meaning: 'We do not know this key.',
    nextStep: 'Check it, or make a new one.',
  ),
  'API_KEY_IN_URL': (
    status: 401,
    meaning:
        'The key was in the web address, where servers and browsers save it.',
    nextStep: 'Replace the key, then send the new one in the header.',
  ),
  'API_KEY_IP_NOT_ALLOWED': (
    status: 403,
    meaning: 'The call came from an address that is not on the key\'s list.',
    nextStep: 'The owner adds the address, or removes the list.',
  ),
  'API_KEY_MALFORMED': (
    status: 401,
    meaning: 'This is not a whole key: cut short, or with a space in it.',
    nextStep: 'Copy it again. `details` has both lengths.',
  ),
  'API_KEY_MISSING': (
    status: 401,
    meaning: 'No key was sent.',
    nextStep: 'Send it in the `api-key` header.',
  ),
  'API_KEY_REVOKED': (
    status: 401,
    meaning: 'The key was switched off for good.',
    nextStep: 'Make a new one.',
  ),
  'API_KEY_SCOPE_REQUIRED': (
    status: 403,
    meaning: 'The key lacks the permission named in `x-scope`.',
    nextStep:
        'Ask the owner to add `details.scope` to the key on the courier website, under API.',
  ),
  'API_KEY_WRONG_ENVIRONMENT': (
    status: 401,
    meaning: 'The key was made for another Waysdrop system.',
    nextStep: 'Check the address and the key.',
  ),
  'API_KEY_WRONG_HEADER': (
    status: 401,
    meaning: 'The key was sent in `Authorization`.',
    nextStep: 'Move it to the `api-key` header.',
  ),
  'API_KEY_WRONG_TYPE': (
    status: 401,
    meaning: 'This is a merchant key (`wsp_`).',
    nextStep: 'Make a courier key on the courier website.',
  ),
  'CODE_INVALID': (
    status: 422,
    meaning: 'The code is missing or wrong.',
    nextStep:
        'Ask the receiver again. `details.attemptsLeft` tries are left (null when no code was sent).',
  ),
  'CODE_LOCKED': (
    status: 423,
    meaning: 'Too many wrong codes for this stop.',
    nextStep:
        'Wait `details.retryAfterSeconds` seconds, then ask the receiver for their newest code.',
  ),
  'CODE_UNAVAILABLE': (
    status: 409,
    meaning: 'The receiver had no working code, so a new one was just sent.',
    nextStep:
        'Ask the receiver for the new code and send it. Don\'t send the same code again.',
  ),
  'COLLECTION_CONFIRM_REQUIRED': (
    status: 409,
    meaning:
        'This pickup is finished by the sender confirming the rider\'s code, not by this call.',
    nextStep:
        'Show the code from `getPickupCode`, or send `photoFallback` if nobody can confirm.',
  ),
  'COMPANY_NOT_ACTIVE': (
    status: 403,
    meaning:
        'The company is paused, suspended, closed or, for a live key, no longer verified.',
    nextStep: 'The owner must contact Waysdrop support.',
  ),
  'IDEMPOTENCY_KEY_INVALID': (
    status: 400,
    meaning: 'The `Idempotency-Key` has a wrong format.',
    nextStep:
        'Use 1 to 255 letters, digits, `_`, `.`, `:` or `-`. A UUID is best.',
  ),
  'IDEMPOTENCY_KEY_REQUIRED': (
    status: 400,
    meaning: 'The `Idempotency-Key` header is missing.',
    nextStep: 'Add it, with a new value for each action.',
  ),
  'IDEMPOTENCY_KEY_REUSED': (
    status: 409,
    meaning: 'This key was used for a different request.',
    nextStep: 'Use a new key for a new action.',
  ),
  'IDEMPOTENCY_REQUEST_IN_PROGRESS': (
    status: 409,
    meaning: 'The first call with this key is still running.',
    nextStep:
        'Wait for `Retry-After`, then send the same request with the same key.',
  ),
  'IDEMPOTENCY_RESPONSE_UNAVAILABLE': (
    status: 409,
    meaning: 'The action was done, but its answer was not kept.',
    nextStep: 'Read the job, rider or vehicle. Do not send the action again.',
  ),
  'INTERNAL_ERROR': (
    status: 500,
    meaning: 'Something broke on our side.',
    nextStep:
        'Try again with the same `Idempotency-Key`, more slowly each time. If it stays, send us the `correlationId`.',
  ),
  'INVALID_CURSOR': (
    status: 400,
    meaning: 'The `cursor` is not one we gave for this list.',
    nextStep: 'Start again without a cursor.',
  ),
  'JOB_ALREADY_COLLECTED': (
    status: 409,
    meaning: 'A package was already collected.',
    nextStep: 'The riders hand the job over in the Waysdrop app.',
  ),
  'JOB_NOT_ACTIVE': (
    status: 409,
    meaning: 'The job is over.',
    nextStep: 'Nothing to do.',
  ),
  'JOB_NOT_FOUND': (
    status: 404,
    meaning: 'No request or job of yours has this id.',
    nextStep:
        'Check the id. The request may have ended, or the job may have left your company.',
  ),
  'JOB_RIDER_CHANGED': (
    status: 409,
    meaning: 'Another rider has the job now.',
    nextStep: 'Read the job, then decide again. `details.riderId` has it now.',
  ),
  'OFFER_NOT_FOUND': (
    status: 404,
    meaning: 'This rider has no open offer on the job.',
    nextStep:
        'Read the request again: another rider may have one. `details.reason` can be `COURIER_BUSY` (has a job) or `COURIER_UNAVAILABLE` (cannot take jobs now).',
  ),
  'ON_SORTING_ROUTE': (
    status: 409,
    meaning: 'The job goes through a sorting centre.',
    nextStep: 'Run it in the Waysdrop app.',
  ),
  'POD_UNPAID': (
    status: 409,
    meaning: 'The receiver has not paid yet.',
    nextStep:
        'Ask them to pay with their own link. Try again when `collect.status` is `PAID`.',
  ),
  'PRACTICE_EVENT_NOT_POSSIBLE': (
    status: 409,
    meaning: 'This cannot happen to the practice job in its current state.',
    nextStep: 'Read the job, then choose an event that fits.',
  ),
  'PROOF_LIMIT_REACHED': (
    status: 409,
    meaning: 'This stop already has 5 unused proofs.',
    nextStep: 'Use the ones you have, or wait until they expire.',
  ),
  'PROOF_NOT_FOUND': (
    status: 404,
    meaning:
        'A proof is unknown, used, older than 24 hours, or for another stop or rider.',
    nextStep: 'Upload it again with `uploadProof`.',
  ),
  'QR_NOT_COLLECTABLE': (
    status: 409,
    meaning: 'There is no code to show now.',
    nextStep:
        'See `details.reason`: `NOT_ARRIVED` (arrive first), `NOT_READY` (wait), `ALREADY_COLLECTED` or `FINISHED` (read the job), `NO_PROOF_NEEDED` (call `completeStop`).',
  ),
  'RATE_LIMITED': (
    status: 429,
    meaning: 'Too many calls. `details.limit` names the limit.',
    nextStep:
        'Wait `Retry-After` seconds, then double the wait each time it happens again.',
  ),
  'RIDER_ALREADY_ON_TEAM': (
    status: 409,
    meaning: 'This rider is already on your team.',
    nextStep: 'Find them with `listRiders`.',
  ),
  'RIDER_CONTACT_REQUIRED': (
    status: 400,
    meaning: 'No `phone` or `email` was sent.',
    nextStep: 'Send at least one.',
  ),
  'RIDER_HAS_ACTIVE_JOB': (
    status: 409,
    meaning: 'The rider has a job.',
    nextStep: 'Finish it, or move it with `assignJob`, then try again.',
  ),
  'RIDER_IS_OWNER': (
    status: 409,
    meaning: 'This is the company owner.',
    nextStep: 'The owner cannot be invited, changed or removed.',
  ),
  'RIDER_NOT_ELIGIBLE': (
    status: 422,
    meaning: 'This rider cannot take the job or vehicle.',
    nextStep:
        'See `details.reason` (`RiderIneligibleReason`) and fix it, or choose another rider.',
  ),
  'RIDER_NOT_FOUND': (
    status: 404,
    meaning: 'No rider of yours has this id.',
    nextStep:
        'Use an `id` from `listRiders`. An invited rider has none until they accept.',
  ),
  'SECRET_KEY_IN_BROWSER': (
    status: 403,
    meaning: 'The call came from a web page, where anyone can copy the key.',
    nextStep: 'Call from your server, and replace this key.',
  ),
  'SERVICE_BUSY': (
    status: 503,
    meaning:
        'We cannot take this call right now. Reads often still work; in maintenance nothing does.',
    nextStep:
        'Wait `Retry-After` seconds, then send the same request again (with the same `Idempotency-Key`, on the calls that take one). Nothing was done.',
  ),
  'STOPS_INVALID_INPUT': (
    status: 400,
    meaning:
        'A value cannot be used here, for example an old `location.capturedAt`, or a `code` at a pickup.',
    nextStep: 'Fix the field in `details.field`.',
  ),
  'STOP_NOT_FOUND': (
    status: 404,
    meaning: 'No such stop, or this rider does not have its job.',
    nextStep: 'Read the job: check `riderId` and the stop ids.',
  ),
  'STOP_OUT_OF_ORDER': (
    status: 409,
    meaning: 'Another stop comes first.',
    nextStep: 'Work on the job\'s `nextStopId`.',
  ),
  'STOP_TRANSITION_CONFLICT': (
    status: 409,
    meaning: 'The stop cannot do this in its current state.',
    nextStep:
        'Read the job and look at the `actions` of the stop. `details.refusal`, `details.canFailAt` or `details.graceEndsAt` can say more.',
  ),
  'TEST_KEY_REQUIRED': (
    status: 403,
    meaning: 'Practice calls need a test key.',
    nextStep: 'Use a key that starts with `wsc_test_`.',
  ),
  'TOO_FAR_FROM_STOP': (
    status: 422,
    meaning: 'The rider is not at the stop, as far as we can tell.',
    nextStep:
        'Send a fresh location when they are within 300 m. `details.reason`: `TOO_FAR` (`details.distanceM` says how far), or `NOT_USED` (we could not trust this location).',
  ),
  'TRANSFER_IN_PROGRESS': (
    status: 409,
    meaning: 'The riders are handing the job over in the app.',
    nextStep: 'Wait until they finish or cancel it.',
  ),
  'UPLOAD_HEIC_UNSUPPORTED': (
    status: 415,
    meaning: 'HEIC photos are not accepted.',
    nextStep: 'Convert the photo to JPG and send it again.',
  ),
  'UPLOAD_NOT_AN_IMAGE': (
    status: 415,
    meaning: 'The file is not a JPG, PNG, WebP or AVIF image.',
    nextStep: 'Send a different file.',
  ),
  'UPLOAD_TOO_LARGE': (
    status: 413,
    meaning: 'The file is over 9 MB.',
    nextStep: 'Make it smaller and send it again.',
  ),
  'VALIDATION_FAILED': (
    status: 400,
    meaning: 'The request has a missing, wrong or unknown field.',
    nextStep: 'Fix each field listed in `details.errors`.',
  ),
  'VEHICLE_ALREADY_EXISTS': (
    status: 409,
    meaning:
        'A vehicle with this registration number or VIN is already on Waysdrop.',
    nextStep:
        'Look for it with `listVehicles`. If it is not yours, contact support.',
  ),
  'VEHICLE_NOT_FOUND': (
    status: 404,
    meaning: 'No vehicle of yours has this id.',
    nextStep: 'Use an `id` from `listVehicles`.',
  ),
  'VEHICLE_ON_ACTIVE_JOB': (
    status: 409,
    meaning: 'The vehicle is on a job.',
    nextStep: 'Try again when the job is over, or move the job first.',
  ),
  'VEHICLE_PHOTO_NOT_FOUND': (
    status: 422,
    meaning: '`imageUrl` is not an address we gave you.',
    nextStep:
        'Upload the photo with `uploadVehiclePhoto` and use its `imageUrl`.',
  ),
  'VEHICLE_TYPE_NOT_FOUND': (
    status: 404,
    meaning: 'Unknown `typeId`.',
    nextStep: 'Take one from `listVehicleTypes`.',
  ),
};

/// The company, this key and the limits.
final class CourierAccount {
  CourierAccount._(
    this.json, {
    required this.company,
    required this.key,
    required this.livemode,
    required this.liveAccess,
    required this.limits,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory CourierAccount.fromJson(Map<String, dynamic> json) =>
      CourierAccount._(
        json,
        company:
            read(json, 'company', objectOf(CourierAccountCompany.fromJson)),
        key: read(json, 'key', objectOf(CourierAccountKey.fromJson)),
        livemode: read(json, 'livemode', asBool),
        liveAccess: read(json, 'liveAccess', LiveAccess._read),
        limits: read(json, 'limits', objectOf(CourierAccountLimits.fromJson)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Your company.
  final CourierAccountCompany company;

  /// The key you called with. Never the secret itself.
  final CourierAccountKey key;

  /// False with a test key, true with a live one.
  final bool livemode;

  /// `NOT_REQUESTED`: the owner has not asked for live access, or Waysdrop said no (the courier website shows why, and the owner can ask again). `REQUESTED`: Waysdrop is checking the company. `APPROVED`: the owner can make live keys.
  ///
  /// There are no other values. A company that is paused, suspended, switched off or closed gets 403 `COMPANY_NOT_ACTIVE` on every call, this one included, with test and live keys. An approved company that is no longer verified gets the same 403 with a live key, while a test key still answers `APPROVED`.
  final LiveAccess liveAccess;

  /// The limits in force now. See "Limits" at the top.
  final CourierAccountLimits limits;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'company': company.toJson(),
        'key': key.toJson(),
        'livemode': livemode,
        'liveAccess': liveAccess,
        'limits': limits.toJson(),
      };
}

/// Your company.
final class CourierAccountCompany {
  CourierAccountCompany._(
    this.json, {
    required this.id,
    required this.name,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory CourierAccountCompany.fromJson(Map<String, dynamic> json) =>
      CourierAccountCompany._(
        json,
        id: read(json, 'id', asString),
        name: read(json, 'name', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The company.
  final String id;

  /// Its name on Waysdrop.
  final String name;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}

/// The key you called with. Never the secret itself.
final class CourierAccountKey {
  CourierAccountKey._(
    this.json, {
    required this.name,
    required this.hint,
    required this.mode,
    required this.scopes,
    required this.expiresAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory CourierAccountKey.fromJson(Map<String, dynamic> json) =>
      CourierAccountKey._(
        json,
        name: read(json, 'name', asString),
        hint: read(json, 'hint', asString),
        mode: read(json, 'mode', CourierKeyMode._read),
        scopes: read(json, 'scopes', listOf(CourierScope._read)),
        expiresAt: read(json, 'expiresAt', nullable(asTime)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The name the owner gave it.
  final String name;

  /// Its start and end, to tell keys apart.
  final String hint;

  /// `test`: practice jobs only. `live`: real jobs.
  final CourierKeyMode mode;

  /// What it may do.
  final List<CourierScope> scopes;

  /// When it stops working. Null: never.
  final DateTime? expiresAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'name': name,
        'hint': hint,
        'mode': mode,
        'scopes': scopes,
        'expiresAt': switch (expiresAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
      };
}

/// `test`: practice jobs only. `live`: real jobs.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const CourierKeyMode._(String value) implements String {
  /// `test`
  static const test = CourierKeyMode._('test');

  /// `live`
  static const live = CourierKeyMode._('live');

  /// Every value this version of the SDK knows.
  static const values = [test, live];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static CourierKeyMode _read(Object? value) =>
      CourierKeyMode._(asString(value));
}

/// What a courier key may do. The owner ticks these when making the key.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const CourierScope._(String value) implements String {
  /// Read requests and jobs
  static const jobsRead = CourierScope._('jobs:read');

  /// Accept, decline and choose the rider
  static const jobsRespond = CourierScope._('jobs:respond');

  /// Run stops, pickup codes and proofs
  static const jobsRun = CourierScope._('jobs:run');

  /// Read, invite, change and remove riders
  static const ridersManage = CourierScope._('riders:manage');

  /// Read, add, change and remove vehicles
  static const vehiclesManage = CourierScope._('vehicles:manage');

  /// Send riders' positions
  static const locationWrite = CourierScope._('location:write');

  /// Every value this version of the SDK knows.
  static const values = [
    jobsRead,
    jobsRespond,
    jobsRun,
    ridersManage,
    vehiclesManage,
    locationWrite
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static CourierScope _read(Object? value) => CourierScope._(asString(value));
}

/// `NOT_REQUESTED`: the owner has not asked for live access, or Waysdrop said no (the courier website shows why, and the owner can ask again). `REQUESTED`: Waysdrop is checking the company. `APPROVED`: the owner can make live keys.
///
/// There are no other values. A company that is paused, suspended, switched off or closed gets 403 `COMPANY_NOT_ACTIVE` on every call, this one included, with test and live keys. An approved company that is no longer verified gets the same 403 with a live key, while a test key still answers `APPROVED`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const LiveAccess._(String value) implements String {
  /// `NOT_REQUESTED`
  static const notRequested = LiveAccess._('NOT_REQUESTED');

  /// `REQUESTED`
  static const requested = LiveAccess._('REQUESTED');

  /// `APPROVED`
  static const approved = LiveAccess._('APPROVED');

  /// Every value this version of the SDK knows.
  static const values = [notRequested, requested, approved];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static LiveAccess _read(Object? value) => LiveAccess._(asString(value));
}

/// The limits in force now. See "Limits" at the top.
final class CourierAccountLimits {
  CourierAccountLimits._(
    this.json, {
    required this.requestsPerMinute,
    required this.companyRequestsPerMinute,
    required this.positionsPerMinute,
    required this.locationsPerCall,
    required this.riderInvitesPerDay,
    required this.newVehiclesPerDay,
    required this.jobDetailReadsPerDay,
    required this.practiceJobsPerDay,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory CourierAccountLimits.fromJson(Map<String, dynamic> json) =>
      CourierAccountLimits._(
        json,
        requestsPerMinute: read(json, 'requestsPerMinute', asInt),
        companyRequestsPerMinute: read(json, 'companyRequestsPerMinute', asInt),
        positionsPerMinute: read(json, 'positionsPerMinute', asInt),
        locationsPerCall: read(json, 'locationsPerCall', asInt),
        riderInvitesPerDay: read(json, 'riderInvitesPerDay', asInt),
        newVehiclesPerDay: read(json, 'newVehiclesPerDay', asInt),
        jobDetailReadsPerDay: read(json, 'jobDetailReadsPerDay', asInt),
        practiceJobsPerDay: read(json, 'practiceJobsPerDay', asInt),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Calls with this key.
  final int requestsPerMinute;

  /// Calls with all keys of the company in this mode.
  final int companyRequestsPerMinute;

  /// Riders' positions, all keys together.
  final int positionsPerMinute;

  /// Riders in one `sendRiderLocations` call.
  final int locationsPerCall;

  /// Invitations.
  final int riderInvitesPerDay;

  /// Vehicles added.
  final int newVehiclesPerDay;

  /// `getJob` answers with customer details.
  final int jobDetailReadsPerDay;

  /// Practice jobs. Test keys only.
  final int practiceJobsPerDay;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'requestsPerMinute': requestsPerMinute,
        'companyRequestsPerMinute': companyRequestsPerMinute,
        'positionsPerMinute': positionsPerMinute,
        'locationsPerCall': locationsPerCall,
        'riderInvitesPerDay': riderInvitesPerDay,
        'newVehiclesPerDay': newVehiclesPerDay,
        'jobDetailReadsPerDay': jobDetailReadsPerDay,
        'practiceJobsPerDay': practiceJobsPerDay,
      };
}

/// A job your riders can take. Nothing about the customer is in it: accept first.
final class JobRequest extends JobOrRequest {
  JobRequest._(
    super.json, {
    required this.id,
    required this.livemode,
    required this.status,
    required this.actions,
    required this.offers,
    required this.pay,
    required this.customerPaysAfterAccept,
    required this.waitingForPayment,
    required this.payOnDelivery,
    required this.isReturn,
    required this.timing,
    required this.vehicleType,
    required this.goods,
    required this.stops,
    required this.distanceKm,
    required this.createdAt,
    required this.practice,
  }) : super._();

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobRequest.fromJson(Map<String, dynamic> json) => JobRequest._(
        json,
        id: read(json, 'id', asString),
        livemode: read(json, 'livemode', asBool),
        status: read(json, 'status', JobStatus._read),
        actions: read(json, 'actions', listOf(JobAction._read)),
        offers: read(json, 'offers', listOf(objectOf(JobOffer.fromJson))),
        pay: read(json, 'pay', asMoney),
        customerPaysAfterAccept: read(json, 'customerPaysAfterAccept', asBool),
        waitingForPayment: read(json, 'waitingForPayment',
            nullable(objectOf(WaitingForPayment.fromJson))),
        payOnDelivery: read(json, 'payOnDelivery', asBool),
        isReturn: read(json, 'isReturn', asBool),
        timing: read(json, 'timing', objectOf(PickupTiming.fromJson)),
        vehicleType: read(json, 'vehicleType', nullable(asString)),
        goods: read(json, 'goods', objectOf(Goods.fromJson)),
        stops: read(json, 'stops', listOf(objectOf(JobRequestStop.fromJson))),
        distanceKm: read(json, 'distanceKm', nullable(asInt)),
        createdAt: read(json, 'createdAt', asTime),
        practice:
            read(json, 'practice', nullable(objectOf(PracticeHelp.fromJson))),
      );

  @override
  final String id;

  @override
  final bool livemode;

  @override
  final JobStatus status;

  /// What you can do now.
  final List<JobAction> actions;

  /// Your riders who can take it, first deadline first. At least one.
  final List<JobOffer> offers;

  /// What your company gets, after Waysdrop's commission.
  final MoneyWire pay;

  /// True: accepting agrees the price, and the job is yours only once the customer has paid.
  final bool customerPaysAfterAccept;

  /// A rider of yours accepted and the customer has not paid yet. Null: nobody of yours is waiting.
  final WaitingForPayment? waitingForPayment;

  /// True: a receiver pays for the goods on their own phone before you hand them over.
  final bool payOnDelivery;

  /// True: a buyer sends an order back to a store.
  final bool isReturn;

  /// When to collect.
  final PickupTiming timing;

  /// The vehicle the customer asked for. Null: any.
  final String? vehicleType;

  /// What is carried.
  final Goods goods;

  /// The route, in visiting order.
  final List<JobRequestStop> stops;

  /// Length of the whole route, in whole kilometres. Null when unknown.
  final int? distanceKm;

  /// When it was booked.
  final DateTime createdAt;

  /// Only on practice jobs. Live jobs do not have this field.
  final PracticeHelp? practice;

  @override
  Map<String, dynamic> toJson() => {
        'object': 'job_request',
        'id': id,
        'livemode': livemode,
        'status': status,
        'actions': actions,
        'offers': [for (final item in offers) item.toJson()],
        'pay': pay.toJson(),
        'customerPaysAfterAccept': customerPaysAfterAccept,
        'waitingForPayment': switch (waitingForPayment) {
          null => null,
          final value => value.toJson()
        },
        'payOnDelivery': payOnDelivery,
        'isReturn': isReturn,
        'timing': timing.toJson(),
        'vehicleType': vehicleType,
        'goods': goods.toJson(),
        'stops': [for (final item in stops) item.toJson()],
        'distanceKm': distanceKm,
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (practice case final value?) 'practice': value.toJson(),
      };
}

/// Where a job is. New values can appear: treat an unknown one as running and read the job again later.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobStatus._(String value) implements String {
  /// Looking for a courier. Only on a `job_request`. Next: `PACKAGE_ASSIGNED`. Do: accept or decline
  static const assigning = JobStatus._('ASSIGNING');

  /// Your rider has it, nothing collected yet. Next: `PACKAGE_COLLECTED` or `CANCELLED`. Do: go to the pickup. The only state in which `assignJob` works
  static const packageAssigned = JobStatus._('PACKAGE_ASSIGNED');

  /// The rider has the goods. Next: `IN_TRANSIT` or a final state. Do: go to the next stop
  static const packageCollected = JobStatus._('PACKAGE_COLLECTED');

  /// On the way to, at, or between drop-offs. Next: a final state. Do: run the stop in `nextStopId`
  static const inTransit = JobStatus._('IN_TRANSIT');

  /// Final. Everything was delivered
  static const delivered = JobStatus._('DELIVERED');

  /// Final. Some drop-offs were delivered, others were not
  static const partiallyDelivered = JobStatus._('PARTIALLY_DELIVERED');

  /// Final. Nothing was delivered and everything went back to the sender
  static const returned = JobStatus._('RETURNED');

  /// Final. The job was cancelled. Do: tell the rider to stop
  static const cancelled = JobStatus._('CANCELLED');

  /// Every value this version of the SDK knows.
  static const values = [
    assigning,
    packageAssigned,
    packageCollected,
    inTransit,
    delivered,
    partiallyDelivered,
    returned,
    cancelled
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static JobStatus _read(Object? value) => JobStatus._(asString(value));
}

/// A call you can make now.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobAction._(String value) implements String {
  /// `acceptJob`
  static const accept = JobAction._('ACCEPT');

  /// `declineJob`
  static const decline = JobAction._('DECLINE');

  /// `assignJob`
  static const assign = JobAction._('ASSIGN');

  /// Every value this version of the SDK knows.
  static const values = [accept, decline, assign];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static JobAction _read(Object? value) => JobAction._(asString(value));
}

/// One of your riders who can take this request.
final class JobOffer {
  JobOffer._(
    this.json, {
    required this.riderId,
    required this.riderName,
    required this.expiresAt,
    required this.distanceToPickupKm,
    required this.nextJob,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobOffer.fromJson(Map<String, dynamic> json) => JobOffer._(
        json,
        riderId: read(json, 'riderId', asString),
        riderName: read(json, 'riderName', nullable(asString)),
        expiresAt: read(json, 'expiresAt', asTime),
        distanceToPickupKm: read(json, 'distanceToPickupKm', nullable(asInt)),
        nextJob: read(json, 'nextJob', asBool),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Send it to `acceptJob` or `declineJob`.
  final String riderId;

  /// Their name, so your dispatcher can choose. Null when unknown.
  final String? riderName;

  /// Answer before this. It can move later; the offer ends sooner only if the job is taken or cancelled.
  final DateTime expiresAt;

  /// About how far the rider is from the pickup, in a straight line, in whole kilometres. Null when unknown.
  final int? distanceToPickupKm;

  /// True: they are on a job now, and this one would follow it.
  final bool nextJob;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'riderName': riderName,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
        'distanceToPickupKm': distanceToPickupKm,
        'nextJob': nextJob,
      };
}

/// An accepted request that the customer still has to pay.
final class WaitingForPayment {
  WaitingForPayment._(
    this.json, {
    required this.riderId,
    required this.payBy,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory WaitingForPayment.fromJson(Map<String, dynamic> json) =>
      WaitingForPayment._(
        json,
        riderId: read(json, 'riderId', asString),
        payBy: read(json, 'payBy', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Your rider who accepted.
  final String riderId;

  /// The customer has until then. It can move a little later.
  final DateTime payBy;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'payBy': payBy.toUtc().toIso8601String(),
      };
}

/// When to collect.
final class PickupTiming {
  PickupTiming._(
    this.json, {
    required this.urgency,
    required this.from,
    required this.to,
    required this.timeZone,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PickupTiming.fromJson(Map<String, dynamic> json) => PickupTiming._(
        json,
        urgency: read(json, 'urgency', PickupUrgency._read),
        from: read(json, 'from', nullable(asTime)),
        to: read(json, 'to', nullable(asTime)),
        timeZone: read(json, 'timeZone', nullable(asString)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// `PRIORITY`: as fast as possible. `STANDARD`: now. `SCHEDULED`: in the window below.
  final PickupUrgency urgency;

  /// Start of the window. Null unless `SCHEDULED`.
  final DateTime? from;

  /// End of the window. Null unless `SCHEDULED`.
  final DateTime? to;

  /// Time zone of the pickup, for showing the window. Null unless `SCHEDULED`.
  final String? timeZone;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'urgency': urgency,
        'from': switch (from) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'to': switch (to) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'timeZone': timeZone,
      };
}

/// `PRIORITY`: as fast as possible. `STANDARD`: now. `SCHEDULED`: in the window below.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PickupUrgency._(String value) implements String {
  /// `PRIORITY`
  static const priority = PickupUrgency._('PRIORITY');

  /// `STANDARD`
  static const standard = PickupUrgency._('STANDARD');

  /// `SCHEDULED`
  static const scheduled = PickupUrgency._('SCHEDULED');

  /// Every value this version of the SDK knows.
  static const values = [priority, standard, scheduled];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static PickupUrgency _read(Object? value) => PickupUrgency._(asString(value));
}

/// What is carried, without anything the sender typed.
final class Goods {
  Goods._(
    this.json, {
    required this.totalWeight,
    required this.packageTypes,
    required this.handling,
    required this.deliverWithinMinutes,
    required this.highValue,
    required this.checkRecipientId,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Goods.fromJson(Map<String, dynamic> json) => Goods._(
        json,
        totalWeight:
            read(json, 'totalWeight', nullable(objectOf(TotalWeight.fromJson))),
        packageTypes: read(json, 'packageTypes', listOf(asString)),
        handling: read(json, 'handling', listOf(GoodsHandling._read)),
        deliverWithinMinutes:
            read(json, 'deliverWithinMinutes', nullable(asInt)),
        highValue: read(json, 'highValue', asBool),
        checkRecipientId: read(json, 'checkRecipientId', asBool),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Null when unknown.
  final TotalWeight? totalWeight;

  /// Names of the package types.
  final List<String> packageTypes;

  /// How to handle them. Empty: nothing special.
  final List<GoodsHandling> handling;

  /// For goods that spoil: deliver within this time after pickup. Null: no limit.
  final int? deliverWithinMinutes;

  /// Worth a lot. The value itself is never shown.
  final bool highValue;

  /// The rider must check the receiver's ID.
  final bool checkRecipientId;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'totalWeight': switch (totalWeight) {
          null => null,
          final value => value.toJson()
        },
        'packageTypes': packageTypes,
        'handling': handling,
        'deliverWithinMinutes': deliverWithinMinutes,
        'highValue': highValue,
        'checkRecipientId': checkRecipientId,
      };
}

/// All packages together.
final class TotalWeight {
  TotalWeight._(
    this.json, {
    required this.kg,
    required this.quantity,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory TotalWeight.fromJson(Map<String, dynamic> json) => TotalWeight._(
        json,
        kg: read(json, 'kg', asString),
        quantity: read(json, 'quantity', asInt),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Kilograms, as a decimal string.
  final String kg;

  /// How many pieces.
  final int quantity;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'kg': kg,
        'quantity': quantity,
      };
}

/// One of: `FRAGILE`, `KEEP_UPRIGHT`, `NO_STACKING`, `KEEP_DRY`, `KEEP_FLAT`, `PERISHABLE`, `TEMPERATURE_CONTROLLED`, `LIQUID`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const GoodsHandling._(String value) implements String {
  /// `FRAGILE`
  static const fragile = GoodsHandling._('FRAGILE');

  /// `KEEP_UPRIGHT`
  static const keepUpright = GoodsHandling._('KEEP_UPRIGHT');

  /// `NO_STACKING`
  static const noStacking = GoodsHandling._('NO_STACKING');

  /// `KEEP_DRY`
  static const keepDry = GoodsHandling._('KEEP_DRY');

  /// `KEEP_FLAT`
  static const keepFlat = GoodsHandling._('KEEP_FLAT');

  /// `PERISHABLE`
  static const perishable = GoodsHandling._('PERISHABLE');

  /// `TEMPERATURE_CONTROLLED`
  static const temperatureControlled =
      GoodsHandling._('TEMPERATURE_CONTROLLED');

  /// `LIQUID`
  static const liquid = GoodsHandling._('LIQUID');

  /// Every value this version of the SDK knows.
  static const values = [
    fragile,
    keepUpright,
    noStacking,
    keepDry,
    keepFlat,
    perishable,
    temperatureControlled,
    liquid
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static GoodsHandling _read(Object? value) => GoodsHandling._(asString(value));
}

/// One stop of a request. Area only.
final class JobRequestStop {
  JobRequestStop._(
    this.json, {
    required this.id,
    required this.kind,
    required this.position,
    required this.area,
    required this.windowStart,
    required this.windowEnd,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobRequestStop.fromJson(Map<String, dynamic> json) =>
      JobRequestStop._(
        json,
        id: read(json, 'id', asString),
        kind: read(json, 'kind', StopKind._read),
        position: read(json, 'position', nullable(asInt)),
        area: read(json, 'area', objectOf(Area.fromJson)),
        windowStart: read(json, 'windowStart', nullable(asTime)),
        windowEnd: read(json, 'windowEnd', nullable(asTime)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The stop. It keeps this id after you accept.
  final String id;

  /// What happens there.
  final StopKind kind;

  /// Its place in the route, from 1.
  final int? position;

  /// Roughly where.
  final Area area;

  /// Do not come before this. Null: any time.
  final DateTime? windowStart;

  /// Do not come after this. Null: any time.
  final DateTime? windowEnd;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'position': position,
        'area': area.toJson(),
        'windowStart': switch (windowStart) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'windowEnd': switch (windowEnd) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
      };
}

/// What happens at a stop.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const StopKind._(String value) implements String {
  /// The rider collects packages
  static const pickup = StopKind._('PICKUP');

  /// The rider delivers packages
  static const dropoff = StopKind._('DROPOFF');

  /// Packages go back to the sender. Added when a drop-off fails
  static const returnToSender = StopKind._('RETURN');

  /// Packages change rider at a sorting centre. Only in the app
  static const handover = StopKind._('HANDOVER');

  /// Every value this version of the SDK knows.
  static const values = [pickup, dropoff, returnToSender, handover];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static StopKind _read(Object? value) => StopKind._(asString(value));
}

/// Roughly where a stop is.
final class Area {
  Area._(
    this.json, {
    required this.city,
    required this.state,
    required this.countryCode,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Area.fromJson(Map<String, dynamic> json) => Area._(
        json,
        city: read(json, 'city', nullable(asString)),
        state: read(json, 'state', nullable(asString)),
        countryCode: read(json, 'countryCode', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// City or local area. Null when unknown.
  final String? city;

  /// State or region. Null when unknown.
  final String? state;

  /// ISO 3166 two letters.
  final String countryCode;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'city': city,
        'state': state,
        'countryCode': countryCode,
      };
}

/// What a real person would know. Only on practice jobs.
final class PracticeHelp {
  PracticeHelp._(
    this.json, {
    required this.dropoffCode,
    required this.wrongCode,
    required this.standHere,
    required this.standTooFar,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PracticeHelp.fromJson(Map<String, dynamic> json) => PracticeHelp._(
        json,
        dropoffCode: read(json, 'dropoffCode', asString),
        wrongCode: read(json, 'wrongCode', asString),
        standHere: read(json, 'standHere', objectOf(PracticePoint.fromJson)),
        standTooFar:
            read(json, 'standTooFar', objectOf(PracticePoint.fromJson)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The receiver's code: send it to `completeStop`.
  final String dropoffCode;

  /// Send this one to see `CODE_INVALID`, and five times to see `CODE_LOCKED`.
  final String wrongCode;

  /// Send this as `location` to be at the stop in `nextStopId`.
  final PracticePoint standHere;

  /// Send this one to see `TOO_FAR_FROM_STOP`.
  final PracticePoint standTooFar;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'dropoffCode': dropoffCode,
        'wrongCode': wrongCode,
        'standHere': standHere.toJson(),
        'standTooFar': standTooFar.toJson(),
      };
}

/// A place to stand, in a practice job.
final class PracticePoint {
  PracticePoint._(
    this.json, {
    required this.lat,
    required this.lon,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PracticePoint.fromJson(Map<String, dynamic> json) => PracticePoint._(
        json,
        lat: read(json, 'lat', asDouble),
        lon: read(json, 'lon', asDouble),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lon;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
      };
}

/// `ACTIVE`: running jobs. `PAST`: finished and cancelled ones. Default `ACTIVE`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobStateFilter._(String value) implements String {
  /// `ACTIVE`
  static const active = JobStateFilter._('ACTIVE');

  /// `PAST`
  static const past = JobStateFilter._('PAST');

  /// Every value this version of the SDK knows.
  static const values = [active, past];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// A job of your company. The same shape in the list and in `getJob`; only `getJob` fills in the customer's details.
final class Job extends JobOrRequest {
  Job._(
    super.json, {
    required this.id,
    required this.livemode,
    required this.status,
    required this.riderId,
    required this.actions,
    required this.nextStopId,
    required this.appOnly,
    required this.customerDetails,
    required this.pay,
    required this.isReturn,
    required this.timing,
    required this.goods,
    required this.stops,
    required this.createdAt,
    required this.updatedAt,
    required this.practice,
  }) : super._();

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Job.fromJson(Map<String, dynamic> json) => Job._(
        json,
        id: read(json, 'id', asString),
        livemode: read(json, 'livemode', asBool),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', nullable(asString)),
        actions: read(json, 'actions', listOf(JobAction._read)),
        nextStopId: read(json, 'nextStopId', nullable(asString)),
        appOnly: read(json, 'appOnly', nullable(AppOnlyReason._read)),
        customerDetails: read(json, 'customerDetails', CustomerDetails._read),
        pay: read(json, 'pay', asMoney),
        isReturn: read(json, 'isReturn', asBool),
        timing: read(json, 'timing', objectOf(PickupTiming.fromJson)),
        goods: read(json, 'goods', nullable(objectOf(Goods.fromJson))),
        stops: read(json, 'stops', listOf(objectOf(JobStop.fromJson))),
        createdAt: read(json, 'createdAt', asTime),
        updatedAt: read(json, 'updatedAt', asTime),
        practice:
            read(json, 'practice', nullable(objectOf(PracticeHelp.fromJson))),
      );

  @override
  final String id;

  @override
  final bool livemode;

  @override
  final JobStatus status;

  /// The rider who has it. Send this id in every stop call. Null while the job rests at a sorting centre, between two riders.
  final String? riderId;

  /// What you can do with the job now. `ASSIGN` only before collection.
  final List<JobAction> actions;

  /// The stop to work on now. Null when the job is over.
  final String? nextStopId;

  /// Null: run it here or in the app. `SORTING_ROUTE`: it goes through a sorting centre, so run it in the app; stop calls answer 409 `ON_SORTING_ROUTE`.
  final AppOnlyReason? appOnly;

  /// `VISIBLE`: `customer` and package names are filled in. `NOT_INCLUDED`: this is a list; call `getJob` for them. `HIDDEN`: the job is over, so nobody gets them any more.
  final CustomerDetails customerDetails;

  /// What your company gets, after Waysdrop's commission. It can change when stops change. On a `CANCELLED` job it is the pay that was agreed, not money you got: the stop's `tripPay` says what a trip to a failed stop earned.
  final MoneyWire pay;

  /// True: a buyer sends an order back to a store.
  final bool isReturn;

  /// When to collect.
  final PickupTiming timing;

  /// What is carried. Null when the job is over.
  final Goods? goods;

  /// The route, in visiting order. Stops that are skipped or cancelled come last.
  final List<JobStop> stops;

  /// When it was booked.
  final DateTime createdAt;

  /// The last change to the job or a stop.
  final DateTime updatedAt;

  /// Only on practice jobs. Live jobs do not have this field.
  final PracticeHelp? practice;

  @override
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'livemode': livemode,
        'status': status,
        'riderId': riderId,
        'actions': actions,
        'nextStopId': nextStopId,
        'appOnly': appOnly,
        'customerDetails': customerDetails,
        'pay': pay.toJson(),
        'isReturn': isReturn,
        'timing': timing.toJson(),
        'goods': switch (goods) { null => null, final value => value.toJson() },
        'stops': [for (final item in stops) item.toJson()],
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        if (practice case final value?) 'practice': value.toJson(),
      };
}

/// Null: run it here or in the app. `SORTING_ROUTE`: it goes through a sorting centre, so run it in the app; stop calls answer 409 `ON_SORTING_ROUTE`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const AppOnlyReason._(String value) implements String {
  /// `SORTING_ROUTE`
  static const sortingRoute = AppOnlyReason._('SORTING_ROUTE');

  /// Every value this version of the SDK knows.
  static const values = [sortingRoute];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static AppOnlyReason _read(Object? value) => AppOnlyReason._(asString(value));
}

/// `VISIBLE`: `customer` and package names are filled in. `NOT_INCLUDED`: this is a list; call `getJob` for them. `HIDDEN`: the job is over, so nobody gets them any more.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const CustomerDetails._(String value) implements String {
  /// `VISIBLE`
  static const visible = CustomerDetails._('VISIBLE');

  /// `NOT_INCLUDED`
  static const notIncluded = CustomerDetails._('NOT_INCLUDED');

  /// `HIDDEN`
  static const hidden = CustomerDetails._('HIDDEN');

  /// Every value this version of the SDK knows.
  static const values = [visible, notIncluded, hidden];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static CustomerDetails _read(Object? value) =>
      CustomerDetails._(asString(value));
}

/// One stop of a job.
final class JobStop {
  JobStop._(
    this.json, {
    required this.id,
    required this.kind,
    required this.status,
    required this.position,
    required this.actions,
    required this.codeRequired,
    required this.area,
    required this.customer,
    required this.packages,
    required this.collect,
    required this.windowStart,
    required this.windowEnd,
    required this.arrivedAt,
    required this.completedAt,
    required this.failedReason,
    required this.tripPay,
    required this.tripPayReview,
    required this.graceEndsAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobStop.fromJson(Map<String, dynamic> json) => JobStop._(
        json,
        id: read(json, 'id', asString),
        kind: read(json, 'kind', StopKind._read),
        status: read(json, 'status', StopStatus._read),
        position: read(json, 'position', nullable(asInt)),
        actions: read(json, 'actions', listOf(StopAction._read)),
        codeRequired: read(json, 'codeRequired', asBool),
        area: read(json, 'area', objectOf(Area.fromJson)),
        customer:
            read(json, 'customer', nullable(objectOf(StopCustomer.fromJson))),
        packages:
            read(json, 'packages', listOf(objectOf(StopPackage.fromJson))),
        collect: read(json, 'collect', nullable(objectOf(Collect.fromJson))),
        windowStart: read(json, 'windowStart', nullable(asTime)),
        windowEnd: read(json, 'windowEnd', nullable(asTime)),
        arrivedAt: read(json, 'arrivedAt', nullable(asTime)),
        completedAt: read(json, 'completedAt', nullable(asTime)),
        failedReason:
            read(json, 'failedReason', nullable(StopFailReason._read)),
        tripPay: read(json, 'tripPay', nullable(asMoney)),
        tripPayReview: read(
            json, 'tripPayReview', nullable(objectOf(TripPayReview.fromJson))),
        graceEndsAt: read(json, 'graceEndsAt', nullable(asTime)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The stop. Use it in the stop calls.
  final String id;

  /// What happens there.
  final StopKind kind;

  /// Where it is now.
  final StopStatus status;

  /// Its place in the route, from 1. Null when it is skipped or cancelled.
  final int? position;

  /// What you can do now. Empty: nothing.
  final List<StopAction> actions;

  /// True: a code finishes this stop. At a `PICKUP` the rider shows it (`getPickupCode`). At a `DROPOFF` or `RETURN` the receiver reads theirs out and you send it (`completeStop`).
  final bool codeRequired;

  /// Roughly where.
  final Area area;

  /// The exact place and contact. Null unless `customerDetails` is `VISIBLE`.
  final StopCustomer? customer;

  /// What to collect or hand over here.
  final List<StopPackage> packages;

  /// Pay on delivery here. Null: nothing to collect.
  final Collect? collect;

  /// Do not come before this. Null: any time.
  final DateTime? windowStart;

  /// Do not come after this. Null: any time.
  final DateTime? windowEnd;

  /// When the rider arrived. Null until then.
  final DateTime? arrivedAt;

  /// When it was finished. Null until then.
  final DateTime? completedAt;

  /// Why it failed. Null unless it failed, or while `graceEndsAt` runs.
  final StopFailReason? failedReason;

  /// What the trip to this failed stop earns, after commission. For a drop-off it is the way there and the way back, and it is set only if staff checked it: else that pay is just part of the job's `pay`. Null when it earns nothing, while staff check it, and when they reject it.
  final MoneyWire? tripPay;

  /// Set when Waysdrop staff check that pay first. It stays here after the job is over. Until they approve, the job's `pay` leaves it out. Null: no check.
  final TripPayReview? tripPayReview;

  /// A failure was reported, and counts from this time. Until then the stop can still be completed. Null: none reported.
  final DateTime? graceEndsAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'status': status,
        'position': position,
        'actions': actions,
        'codeRequired': codeRequired,
        'area': area.toJson(),
        'customer': switch (customer) {
          null => null,
          final value => value.toJson()
        },
        'packages': [for (final item in packages) item.toJson()],
        'collect': switch (collect) {
          null => null,
          final value => value.toJson()
        },
        'windowStart': switch (windowStart) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'windowEnd': switch (windowEnd) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'arrivedAt': switch (arrivedAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'completedAt': switch (completedAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'failedReason': failedReason,
        'tripPay': switch (tripPay) {
          null => null,
          final value => value.toJson()
        },
        'tripPayReview': switch (tripPayReview) {
          null => null,
          final value => value.toJson()
        },
        'graceEndsAt': switch (graceEndsAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
      };
}

/// Where a stop is.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const StopStatus._(String value) implements String {
  /// Not started; an earlier stop comes first. Next: `EN_ROUTE`, `SKIPPED` or `CANCELLED`. Do: wait
  static const pending = StopStatus._('PENDING');

  /// The rider is on the way. Set by Waysdrop when the job is accepted or the stop before it ends. Next: `ARRIVED`, `COMPLETED`, `FAILED`, `SKIPPED` or `CANCELLED`. Do: call `arriveAtStop` when there
  static const enRoute = StopStatus._('EN_ROUTE');

  /// The rider is there. Next: `COMPLETED` or `FAILED`. Do: finish it
  static const arrived = StopStatus._('ARRIVED');

  /// Final. Done
  static const completed = StopStatus._('COMPLETED');

  /// Final. It could not be done; `failedReason` says why
  static const failed = StopStatus._('FAILED');

  /// Final. Not visited, because its packages were never collected
  static const skipped = StopStatus._('SKIPPED');

  /// Final. Removed with the job or by the sender
  static const cancelled = StopStatus._('CANCELLED');

  /// Every value this version of the SDK knows.
  static const values = [
    pending,
    enRoute,
    arrived,
    completed,
    failed,
    skipped,
    cancelled
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static StopStatus _read(Object? value) => StopStatus._(asString(value));
}

/// A call you can make now for this stop, for the rider who has the job. An empty list means nothing to do here yet, or ever.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const StopAction._(String value) implements String {
  /// `startStop`
  static const start = StopAction._('START');

  /// `arriveAtStop`
  static const arrive = StopAction._('ARRIVE');

  /// `getPickupCode`
  static const getPickupCode = StopAction._('GET_PICKUP_CODE');

  /// `completeStop`
  static const complete = StopAction._('COMPLETE');

  /// `failStop`
  static const fail = StopAction._('FAIL');

  /// Every value this version of the SDK knows.
  static const values = [start, arrive, getPickupCode, complete, fail];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static StopAction _read(Object? value) => StopAction._(asString(value));
}

/// The exact place and who to ask for. Personal data: show it to the rider and delete it when the job is over.
final class StopCustomer {
  StopCustomer._(
    this.json, {
    required this.addressLine1,
    required this.floor,
    required this.landmark,
    required this.lat,
    required this.lon,
    required this.contactName,
    required this.contactPhone,
    required this.instructions,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory StopCustomer.fromJson(Map<String, dynamic> json) => StopCustomer._(
        json,
        addressLine1: read(json, 'addressLine1', asString),
        floor: read(json, 'floor', nullable(asString)),
        landmark: read(json, 'landmark', nullable(asString)),
        lat: read(json, 'lat', nullable(asDouble)),
        lon: read(json, 'lon', nullable(asDouble)),
        contactName: read(json, 'contactName', nullable(asString)),
        contactPhone: read(json, 'contactPhone', nullable(asString)),
        instructions: read(json, 'instructions', nullable(asString)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Street address.
  final String addressLine1;

  /// Floor or unit. Null when not given.
  final String? floor;

  /// Something near it. Null when not given.
  final String? landmark;

  /// Latitude of the pin. Null when there is no good pin: use the address.
  final double? lat;

  /// Longitude of the pin. Null together with `lat`.
  final double? lon;

  /// Who to ask for. Null when not given.
  final String? contactName;

  /// Their phone, with country code. Null when not given.
  final String? contactPhone;

  /// Their note for the rider. Null when not given.
  final String? instructions;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'addressLine1': addressLine1,
        'floor': floor,
        'landmark': landmark,
        'lat': lat,
        'lon': lon,
        'contactName': contactName,
        'contactPhone': contactPhone,
        'instructions': instructions,
      };
}

/// A package at a stop.
final class StopPackage {
  StopPackage._(
    this.json, {
    required this.id,
    required this.name,
    required this.description,
    required this.quantity,
    required this.packageType,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory StopPackage.fromJson(Map<String, dynamic> json) => StopPackage._(
        json,
        id: read(json, 'id', asString),
        name: read(json, 'name', nullable(asString)),
        description: read(json, 'description', nullable(asString)),
        quantity: read(json, 'quantity', asInt),
        packageType: read(json, 'packageType', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The package. The same id at its pickup and its drop-off.
  final String id;

  /// What the sender called it. Null unless `customerDetails` is `VISIBLE`.
  final String? name;

  /// More about it. Null when not given, or unless `customerDetails` is `VISIBLE`.
  final String? description;

  /// How many pieces.
  final int quantity;

  /// Its type.
  final String packageType;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'quantity': quantity,
        'packageType': packageType,
      };
}

/// Pay on delivery at this drop-off. The receiver pays Waysdrop on their own phone. The rider never takes money.
final class Collect {
  Collect._(
    this.json, {
    required this.amount,
    required this.status,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Collect.fromJson(Map<String, dynamic> json) => Collect._(
        json,
        amount: read(json, 'amount', asMoney),
        status: read(json, 'status', CollectStatus._read),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// What the receiver pays.
  final MoneyWire amount;

  /// Complete the stop only when `PAID`.
  final CollectStatus status;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'amount': amount.toJson(),
        'status': status,
      };
}

/// Where the payment of a pay-on-delivery drop-off is.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const CollectStatus._(String value) implements String {
  /// The goods are not collected yet
  static const notOpen = CollectStatus._('NOT_OPEN');

  /// The receiver can pay now
  static const awaitingPayment = CollectStatus._('AWAITING_PAYMENT');

  /// Paid. The stop can be completed
  static const paid = CollectStatus._('PAID');

  /// Waysdrop support is looking at it
  static const locked = CollectStatus._('LOCKED');

  /// Ended unpaid
  static const closed = CollectStatus._('CLOSED');

  /// Paid back
  static const refunded = CollectStatus._('REFUNDED');

  /// Every value this version of the SDK knows.
  static const values = [
    notOpen,
    awaitingPayment,
    paid,
    locked,
    closed,
    refunded
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static CollectStatus _read(Object? value) => CollectStatus._(asString(value));
}

/// Why a stop could not be done.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const StopFailReason._(String value) implements String {
  /// Nobody answers at the stop
  static const recipientUnreachable = StopFailReason._('RECIPIENT_UNREACHABLE');

  /// The place cannot be found
  static const addressNotFound = StopFailReason._('ADDRESS_NOT_FOUND');

  /// They refuse to hand over or take the goods
  static const recipientRefused = StopFailReason._('RECIPIENT_REFUSED');

  /// The rider cannot get in
  static const accessDenied = StopFailReason._('ACCESS_DENIED');

  /// The place is not safe
  static const unsafe = StopFailReason._('UNSAFE');

  /// Something else; add a `note`
  static const other = StopFailReason._('OTHER');

  /// Every value this version of the SDK knows.
  static const values = [
    recipientUnreachable,
    addressNotFound,
    recipientRefused,
    accessDenied,
    unsafe,
    other
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static StopFailReason _read(Object? value) =>
      StopFailReason._(asString(value));
}

/// The check of the pay for a failed pickup or drop-off.
final class TripPayReview {
  TripPayReview._(
    this.json, {
    required this.status,
    required this.amount,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory TripPayReview.fromJson(Map<String, dynamic> json) => TripPayReview._(
        json,
        status: read(json, 'status', TripPayReviewStatus._read),
        amount: read(json, 'amount', asMoney),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Where the check is.
  final TripPayReviewStatus status;

  /// What your company gets if it is approved, after commission.
  final MoneyWire amount;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'status': status,
        'amount': amount.toJson(),
      };
}

/// Where the check of the trip pay is.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const TripPayReviewStatus._(String value) implements String {
  /// Staff are checking it; nothing is paid yet. Next: `APPROVED` or `REJECTED`. Do: nothing, wait for `job.changed`
  static const underReview = TripPayReviewStatus._('UNDER_REVIEW');

  /// Final. It is paid to your company: at once, or, for a drop-off approved while the job still runs, with the job's `pay`
  static const approved = TripPayReviewStatus._('APPROVED');

  /// Final. It is not paid. Contact support if you have a question
  static const rejected = TripPayReviewStatus._('REJECTED');

  /// Every value this version of the SDK knows.
  static const values = [underReview, approved, rejected];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static TripPayReviewStatus _read(Object? value) =>
      TripPayReviewStatus._(asString(value));
}

/// What `getJob` gives: a [Job] that is yours, or a [JobRequest] you can still accept or decline. Switch on it.
sealed class JobOrRequest {
  JobOrRequest._(this.json);

  factory JobOrRequest.fromJson(Map<String, dynamic> json) =>
      switch (json['object']) {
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
final class UnknownJobOrRequest extends JobOrRequest {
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

/// Who takes it.
final class AcceptJobRequest {
  /// Give what the call needs; leave the rest out.
  const AcceptJobRequest({
    required this.riderId,
  });

  /// A rider from the request's `offers`.
  final String riderId;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
      };
}

/// What accepting did.
final class AcceptJobResult {
  AcceptJobResult._(
    this.json, {
    required this.status,
    required this.payBy,
    required this.job,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory AcceptJobResult.fromJson(Map<String, dynamic> json) =>
      AcceptJobResult._(
        json,
        status: read(json, 'status', AcceptStatus._read),
        payBy: read(json, 'payBy', nullable(asTime)),
        job: read(json, 'job', nullable(objectOf(JobProgress.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// `ASSIGNED`: the job is yours. `PENDING_PAYMENT`: the price is agreed and the customer pays now. Wait for `job.assigned` (paid, it is yours). If they miss `payBy`, you get `job.changed` with `PAYMENT_MISSED` and the request opens again. The rider who accepted can't accept this job again, not even at a higher price. Another rider of yours can, while `getJob` lists them in `offers`. If it answers `JOB_NOT_FOUND`, none of your riders can. `job.request_closed` means it is gone.
  final AcceptStatus status;

  /// With `PENDING_PAYMENT`: the customer has until then. Else null.
  final DateTime? payBy;

  /// The job. Null with `PENDING_PAYMENT`. Call `getJob` for the address and contacts.
  final JobProgress? job;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'status': status,
        'payBy': switch (payBy) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'job': switch (job) { null => null, final value => value.toJson() },
      };
}

/// `ASSIGNED`: the job is yours. `PENDING_PAYMENT`: the price is agreed and the customer pays now. Wait for `job.assigned` (paid, it is yours). If they miss `payBy`, you get `job.changed` with `PAYMENT_MISSED` and the request opens again. The rider who accepted can't accept this job again, not even at a higher price. Another rider of yours can, while `getJob` lists them in `offers`. If it answers `JOB_NOT_FOUND`, none of your riders can. `job.request_closed` means it is gone.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const AcceptStatus._(String value) implements String {
  /// `ASSIGNED`
  static const assigned = AcceptStatus._('ASSIGNED');

  /// `PENDING_PAYMENT`
  static const pendingPayment = AcceptStatus._('PENDING_PAYMENT');

  /// Every value this version of the SDK knows.
  static const values = [assigned, pendingPayment];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static AcceptStatus _read(Object? value) => AcceptStatus._(asString(value));
}

/// The answer of every write on a job: ids, states and what you can do next. Never customer details; call `getJob` for those.
final class JobProgress {
  JobProgress._(
    this.json, {
    required this.jobId,
    required this.status,
    required this.riderId,
    required this.actions,
    required this.nextStopId,
    required this.stops,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobProgress.fromJson(Map<String, dynamic> json) => JobProgress._(
        json,
        jobId: read(json, 'jobId', asString),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', nullable(asString)),
        actions: read(json, 'actions', listOf(JobAction._read)),
        nextStopId: read(json, 'nextStopId', nullable(asString)),
        stops: read(json, 'stops', listOf(objectOf(StopProgress.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job.
  final String jobId;

  /// Where the job is now.
  final JobStatus status;

  /// The rider who has it. Null while it is a request, or while the job rests at a sorting centre, between two riders.
  final String? riderId;

  /// What you can do with the job now.
  final List<JobAction> actions;

  /// The stop to work on now. Null when the job is over, or not yours yet.
  final String? nextStopId;

  /// The route, in visiting order.
  final List<StopProgress> stops;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'jobId': jobId,
        'status': status,
        'riderId': riderId,
        'actions': actions,
        'nextStopId': nextStopId,
        'stops': [for (final item in stops) item.toJson()],
      };
}

/// Where a stop is.
final class StopProgress {
  StopProgress._(
    this.json, {
    required this.id,
    required this.kind,
    required this.status,
    required this.actions,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory StopProgress.fromJson(Map<String, dynamic> json) => StopProgress._(
        json,
        id: read(json, 'id', asString),
        kind: read(json, 'kind', StopKind._read),
        status: read(json, 'status', StopStatus._read),
        actions: read(json, 'actions', listOf(StopAction._read)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The stop.
  final String id;

  /// What happens there.
  final StopKind kind;

  /// Where it is now.
  final StopStatus status;

  /// What you can do now. Empty: nothing.
  final List<StopAction> actions;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'status': status,
        'actions': actions,
      };
}

/// Who declines, and why.
final class DeclineJobRequest {
  /// Give what the call needs; leave the rest out.
  const DeclineJobRequest({
    required this.riderIds,
    this.reason,
    this.note,
  });

  /// Riders from the request's `offers`. Name all of them to refuse for the company.
  final List<String> riderIds;

  /// Why. Optional.
  final DeclineReason? reason;

  /// More about it, for Waysdrop staff. Optional.
  final String? note;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderIds': riderIds,
        if (reason case final value?) 'reason': value,
        if (note case final value?) 'note': value,
      };
}

/// Why your riders decline.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const DeclineReason._(String value) implements String {
  /// The pay is too low
  static const priceTooLow = DeclineReason._('PRICE_TOO_LOW');

  /// The pickup or route is too far
  static const tooFar = DeclineReason._('TOO_FAR');

  /// Not free now
  static const notAvailable = DeclineReason._('NOT_AVAILABLE');

  /// The goods do not suit the vehicle
  static const cantCarry = DeclineReason._('CANT_CARRY');

  /// Something else; add a `note`
  static const other = DeclineReason._('OTHER');

  /// Every value this version of the SDK knows.
  static const values = [priceTooLow, tooFar, notAvailable, cantCarry, other];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// What declining did.
final class DeclineJobResult {
  DeclineJobResult._(
    this.json, {
    required this.declinedRiderIds,
    required this.remainingRiderIds,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory DeclineJobResult.fromJson(Map<String, dynamic> json) =>
      DeclineJobResult._(
        json,
        declinedRiderIds: read(json, 'declinedRiderIds', listOf(asString)),
        remainingRiderIds: read(json, 'remainingRiderIds', listOf(asString)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Riders whose offer has ended.
  final List<String> declinedRiderIds;

  /// Your riders who can still take it. Empty: the request is closed for you.
  final List<String> remainingRiderIds;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'declinedRiderIds': declinedRiderIds,
        'remainingRiderIds': remainingRiderIds,
      };
}

/// From whom to whom.
final class AssignJobRequest {
  /// Give what the call needs; leave the rest out.
  const AssignJobRequest({
    required this.riderId,
    required this.expectedRiderId,
  });

  /// The rider who gets the job.
  final String riderId;

  /// The rider who has it now (the job's `riderId`). If that changed, nothing moves and you get 409 `JOB_RIDER_CHANGED`.
  final String expectedRiderId;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'expectedRiderId': expectedRiderId,
      };
}

/// Who is on the way.
final class StartStopRequest {
  /// Give what the call needs; leave the rest out.
  const StartStopRequest({
    required this.riderId,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
      };
}

/// What the action did.
final class StopActionResult {
  StopActionResult._(
    this.json, {
    required this.stopId,
    required this.job,
    required this.returnStopIds,
    required this.skippedStopIds,
    required this.tripPay,
    required this.tripPayReview,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory StopActionResult.fromJson(Map<String, dynamic> json) =>
      StopActionResult._(
        json,
        stopId: read(json, 'stopId', asString),
        job: read(json, 'job', objectOf(JobProgress.fromJson)),
        returnStopIds: read(json, 'returnStopIds', listOf(asString)),
        skippedStopIds: read(json, 'skippedStopIds', listOf(asString)),
        tripPay: read(json, 'tripPay', nullable(asMoney)),
        tripPayReview: read(
            json, 'tripPayReview', nullable(objectOf(TripPayReview.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The stop you acted on.
  final String stopId;

  /// The job as it is now. Go on with `nextStopId`.
  final JobProgress job;

  /// Returns to the sender that a failed drop-off added. Else empty.
  final List<String> returnStopIds;

  /// Drop-offs a failed pickup made pointless. Else empty.
  final List<String> skippedStopIds;

  /// What the trip to a failed stop earns, after commission. For a drop-off, set only if staff checked it. Null when it earns nothing, while staff check it, and when they reject it.
  final MoneyWire? tripPay;

  /// Set when Waysdrop staff check the trip pay of a failed pickup or drop-off before paying it. A drop-off is checked when only your server said the rider was there. Null: no check.
  final TripPayReview? tripPayReview;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'stopId': stopId,
        'job': job.toJson(),
        'returnStopIds': returnStopIds,
        'skippedStopIds': skippedStopIds,
        'tripPay': switch (tripPay) {
          null => null,
          final value => value.toJson()
        },
        'tripPayReview': switch (tripPayReview) {
          null => null,
          final value => value.toJson()
        },
      };
}

/// Who arrived, and where they are.
final class ArriveAtStopRequest {
  /// Give what the call needs; leave the rest out.
  const ArriveAtStopRequest({
    required this.riderId,
    required this.location,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// Where they are now.
  final RiderLocation location;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'location': location.toJson(),
      };
}

/// Where the rider is, as their phone measured it.
final class RiderLocation {
  /// Give what the call needs; leave the rest out.
  const RiderLocation({
    required this.lat,
    required this.lon,
    this.accuracyM,
    this.capturedAt,
    this.mocked,
  });

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lon;

  /// How exact it is, in metres, as the phone says. Left out: unknown, and no accuracy is counted in your favour.
  final double? accuracyM;

  /// When the phone measured it. At most 2 minutes ago in a stop call, 60 seconds in `sendRiderLocations`, and never in the future. Left out: now.
  final DateTime? capturedAt;

  /// True when the phone says the position is simulated. Always pass it on when you know it. Left out: false.
  final bool? mocked;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
        if (accuracyM case final value?) 'accuracyM': value,
        if (capturedAt case final value?)
          'capturedAt': value.toUtc().toIso8601String(),
        if (mocked case final value?) 'mocked': value,
      };
}

/// What the rider shows at a pickup. Secret.
final class PickupCode {
  PickupCode._(
    this.json, {
    required this.stopId,
    required this.riderId,
    required this.code,
    required this.qrText,
    required this.expiresAt,
    required this.confirmBy,
    required this.linkSent,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PickupCode.fromJson(Map<String, dynamic> json) => PickupCode._(
        json,
        stopId: read(json, 'stopId', asString),
        riderId: read(json, 'riderId', asString),
        code: read(json, 'code', asString),
        qrText: read(json, 'qrText', asString),
        expiresAt: read(json, 'expiresAt', asTime),
        confirmBy: read(json, 'confirmBy', PickupConfirmBy._read),
        linkSent: read(json, 'linkSent', asBool),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The pickup.
  final String stopId;

  /// Only this rider may show it.
  final String riderId;

  /// 4 digits. Keep it as text.
  final String code;

  /// Draw exactly this text as a QR code, unchanged: the same one the Waysdrop app shows. Works once. About 230 characters, so use the low error correction level (L), dark on a white background, and no logo.
  final String qrText;

  /// The QR stops working then, about 45 seconds after you asked. Ask again for a new one, about every 30 seconds while it is on screen. The digits stay the same.
  final DateTime expiresAt;

  /// Who confirms: the `STORE`, the `SENDER` in their app, or the `CONTACT` at the pickup, through a link we send them.
  final PickupConfirmBy confirmBy;

  /// True: the contact has their link.
  final bool linkSent;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'stopId': stopId,
        'riderId': riderId,
        'code': code,
        'qrText': qrText,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
        'confirmBy': confirmBy,
        'linkSent': linkSent,
      };
}

/// Who confirms: the `STORE`, the `SENDER` in their app, or the `CONTACT` at the pickup, through a link we send them.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PickupConfirmBy._(String value) implements String {
  /// `STORE`
  static const store = PickupConfirmBy._('STORE');

  /// `SENDER`
  static const sender = PickupConfirmBy._('SENDER');

  /// `CONTACT`
  static const contact = PickupConfirmBy._('CONTACT');

  /// Every value this version of the SDK knows.
  static const values = [store, sender, contact];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static PickupConfirmBy _read(Object? value) =>
      PickupConfirmBy._(asString(value));
}

/// One image for one stop.
final class UploadProofRequest {
  /// What to upload.
  const UploadProofRequest({
    required this.riderId,
    required this.stopId,
    required this.kind,
    required this.file,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// The stop it proves.
  final String stopId;

  /// What the image is.
  final ProofKind kind;

  /// The image: JPG, PNG, WebP or AVIF, up to 9 MB.
  final CourierFile file;

  /// The text fields of the form. The file goes after them.
  Map<String, String> toFields() => {
        'riderId': riderId,
        'stopId': stopId,
        'kind': kind,
      };
}

/// What the image is.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const ProofKind._(String value) implements String {
  /// `PHOTO`
  static const photo = ProofKind._('PHOTO');

  /// `SIGNATURE`
  static const signature = ProofKind._('SIGNATURE');

  /// Every value this version of the SDK knows.
  static const values = [photo, signature];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static ProofKind _read(Object? value) => ProofKind._(asString(value));
}

/// A stored image, not used yet.
final class Proof {
  Proof._(
    this.json, {
    required this.id,
    required this.kind,
    required this.stopId,
    required this.riderId,
    required this.expiresAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Proof.fromJson(Map<String, dynamic> json) => Proof._(
        json,
        id: read(json, 'id', asString),
        kind: read(json, 'kind', ProofKind._read),
        stopId: read(json, 'stopId', asString),
        riderId: read(json, 'riderId', asString),
        expiresAt: read(json, 'expiresAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Send it in `proofIds`.
  final String id;

  /// What it is.
  final ProofKind kind;

  /// The only stop it works for.
  final String stopId;

  /// The only rider it works for.
  final String riderId;

  /// It is deleted then if you have not used it.
  final DateTime expiresAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'stopId': stopId,
        'riderId': riderId,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };
}

/// How the stop was finished.
final class CompleteStopRequest {
  /// Give what the call needs; leave the rest out.
  const CompleteStopRequest({
    required this.riderId,
    required this.location,
    this.code,
    this.proofIds,
    this.receiverName,
    this.photoFallback,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// Where the rider is now.
  final RiderLocation location;

  /// The receiver's 4 digits. Required at a drop-off or return with `codeRequired: true`. Do not send it at a pickup. Keep it as text: `0482` is a real code.
  final String? code;

  /// Up to one photo and one signature from `uploadProof`. Optional, except with `photoFallback` (one photo).
  final List<String>? proofIds;

  /// Who took it. Optional. Drop-offs and returns only.
  final String? receiverName;

  /// Only at a pickup, when nobody can confirm the code.
  final PhotoFallback? photoFallback;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'location': location.toJson(),
        if (code case final value?) 'code': value,
        if (proofIds case final value?) 'proofIds': value,
        if (receiverName case final value?) 'receiverName': value,
        if (photoFallback case final value?) 'photoFallback': value.toJson(),
      };
}

/// Only for a pickup nobody can confirm.
final class PhotoFallback {
  /// Give what the call needs; leave the rest out.
  const PhotoFallback({
    required this.reason,
    this.note,
  });

  /// Why.
  final PhotoFallbackReason reason;

  /// More about it. Required with `OTHER`.
  final String? note;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'reason': reason,
        if (note case final value?) 'note': value,
      };
}

/// Why nobody could confirm the rider's pickup code.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PhotoFallbackReason._(String value) implements String {
  /// The sender has no phone or internet
  static const noPhoneOrInternet =
      PhotoFallbackReason._('NO_PHONE_OR_INTERNET');

  /// Their link did not arrive
  static const linkNotReceived = PhotoFallbackReason._('LINK_NOT_RECEIVED');

  /// The code was refused
  static const codeNotAccepted = PhotoFallbackReason._('CODE_NOT_ACCEPTED');

  /// Nobody there may confirm
  static const nobodyAbleToConfirm =
      PhotoFallbackReason._('NOBODY_ABLE_TO_CONFIRM');

  /// Something else; `note` is then required
  static const other = PhotoFallbackReason._('OTHER');

  /// Every value this version of the SDK knows.
  static const values = [
    noPhoneOrInternet,
    linkNotReceived,
    codeNotAccepted,
    nobodyAbleToConfirm,
    other
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// Why the stop could not be done.
final class FailStopRequest {
  /// Give what the call needs; leave the rest out.
  const FailStopRequest({
    required this.riderId,
    required this.location,
    required this.reason,
    this.note,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// Where the rider is now.
  final RiderLocation location;

  /// What happened.
  final StopFailReason reason;

  /// More about it. Optional.
  final String? note;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'location': location.toJson(),
        'reason': reason,
        if (note case final value?) 'note': value,
      };
}

/// Which kind.
final class CreatePracticeJobRequest {
  /// Give what the call needs; leave the rest out.
  const CreatePracticeJobRequest({
    required this.scenario,
  });

  /// What happens in it.
  final PracticeScenario scenario;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'scenario': scenario,
      };
}

/// A kind of practice job.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PracticeScenario._(String value) implements String {
  /// One pickup, one drop-off
  static const simple = PracticeScenario._('simple');

  /// One pickup, three drop-offs
  static const threeDrops = PracticeScenario._('three_drops');

  /// The receiver pays before you hand over
  static const payOnDelivery = PracticeScenario._('pay_on_delivery');

  /// The customer pays only after you accept, so `acceptJob` answers `PENDING_PAYMENT`
  static const priceOffer = PracticeScenario._('price_offer');

  /// Nobody can take the drop-off. Arrive and call `failStop`, then take the goods back
  static const returnToSender = PracticeScenario._('return');

  /// Every value this version of the SDK knows.
  static const values = [
    simple,
    threeDrops,
    payOnDelivery,
    priceOffer,
    returnToSender
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// What should happen.
final class PlayPracticeEventRequest {
  /// Give what the call needs; leave the rest out.
  const PlayPracticeEventRequest({
    required this.event,
  });

  /// Who does what.
  final PracticeEvent event;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'event': event,
      };
}

/// What the other side does.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PracticeEvent._(String value) implements String {
  /// The sender confirms the rider's code, once the rider has arrived
  static const senderConfirmsPickup = PracticeEvent._('sender_confirms_pickup');

  /// The receiver pays, in a `pay_on_delivery` job, once the goods are collected. No webhook: `collect.status` on the job turns `PAID`
  static const receiverPays = PracticeEvent._('receiver_pays');

  /// The customer pays, in a `price_offer` job you accepted. The job is then yours, unless that rider has another running job by now
  static const customerPays = PracticeEvent._('customer_pays');

  /// The customer does not pay in time. The request opens again (`job.changed` with `PAYMENT_MISSED`), but the rider who accepted can't accept it again, as in a real job. The second time the job is cancelled (`job.request_closed`). When none of your other riders can take it, `job.request_closed` comes when the request ends: wait, or play `request_expires` or `another_courier_accepts`
  static const customerMissesPayment =
      PracticeEvent._('customer_misses_payment');

  /// A drop-off the rider has not arrived at yet moves, on a job you have
  static const customerChangesAddress =
      PracticeEvent._('customer_changes_address');

  /// The customer cancels. On a request you get `job.request_closed`; on your job `job.cancelled`, and only until the goods are collected
  static const customerCancels = PracticeEvent._('customer_cancels');

  /// Someone else takes the request. Not while the customer is paying
  static const anotherCourierAccepts =
      PracticeEvent._('another_courier_accepts');

  /// Nobody answered in time. Not while the customer is paying
  static const requestExpires = PracticeEvent._('request_expires');

  /// Every value this version of the SDK knows.
  static const values = [
    senderConfirmsPickup,
    receiverPays,
    customerPays,
    customerMissesPayment,
    customerChangesAddress,
    customerCancels,
    anotherCourierAccepts,
    requestExpires
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// What your webhook address would have got.
final class PracticeEventList {
  PracticeEventList._(
    this.json, {
    required this.items,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PracticeEventList.fromJson(Map<String, dynamic> json) =>
      PracticeEventList._(
        json,
        items: read(json, 'items', listOf(objectOf(CourierEvent.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The last 100 practice events, newest first. No pages.
  final List<CourierEvent> items;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'items': [for (final item in items) item.toJson()],
      };
}

/// The ten event types Waysdrop sends a courier company: jobs, riders, vehicles
/// and `ping`, which the website's test button sends.
const courierEventTypes = <String>[
  'job.requested',
  'job.request_closed',
  'job.assigned',
  'job.unassigned',
  'job.changed',
  'job.cancelled',
  'job.completed',
  'rider.updated',
  'vehicle.updated',
  'ping',
];

/// An event Waysdrop sent you. Make one with `constructCourierEvent`, then
/// switch on it: each class has its own typed `data`. New types can appear, so
/// keep a default branch: do nothing there and answer 2xx. Do the same for a
/// `ping` (the website's test button).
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
        'job.requested' => JobRequestedEvent._(json),
        'job.request_closed' => JobRequestClosedEvent._(json),
        'job.assigned' => JobAssignedEvent._(json),
        'job.unassigned' => JobUnassignedEvent._(json),
        'job.changed' => JobChangedEvent._(json),
        'job.cancelled' => JobCancelledEvent._(json),
        'job.completed' => JobCompletedEvent._(json),
        'rider.updated' => RiderUpdatedEvent._(json),
        'vehicle.updated' => VehicleUpdatedEvent._(json),
        'ping' => PingEvent._(json),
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

/// `job.requested`: Your riders can take a job.
///
/// Sent when: an offer reaches a rider of the company. One event per company and job, not per rider. It is sent again when a new round of offers starts after the request closed: treat the newest one as current.
final class JobRequestedEvent extends CourierEvent {
  JobRequestedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobRequestedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.requested';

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
  final JobRequestedData data;
}

/// `job.request_closed`: None of your riders can take the job any more.
///
/// Sent when: the company's last open offer on the job ends without the job becoming its own. A request that simply ran out is announced when the next round of offers starts, not at the exact minute: go by `expiresAt`.
final class JobRequestClosedEvent extends CourierEvent {
  JobRequestClosedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobRequestClosedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.request_closed';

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
  final JobRequestClosedData data;
}

/// `job.assigned`: A rider of yours has the job.
///
/// Sent when: a rider of the company accepts, or the job moves to another of its riders, through the API or the app.
final class JobAssignedEvent extends CourierEvent {
  JobAssignedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobAssignedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.assigned';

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
  final JobAssignedData data;
}

/// `job.unassigned`: The job left your company.
///
/// Sent when: a handover in the app gives the job to a rider outside the company. The reason `OTHER` is reserved, nothing sends it today.
final class JobUnassignedEvent extends CourierEvent {
  JobUnassignedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobUnassignedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.unassigned';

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
  final JobUnassignedData data;
}

/// `job.changed`: The state, stops or pay of your job changed, or a request got more time or opened again.
///
/// Sent when: the job or one of its stops moves to another state, stops are added or removed, the pay changes, the deadline of a request moves, or an accepted request is not paid in time and opens again, or staff decide about the pay of a failed pickup or drop-off. Not for a change that has its own event (assigned, cancelled, completed). A collection sends several events, first with STOPS and then with STATUS: read the job after each. With PAYMENT_MISSED and expiresAt null, none of your riders can take the job now; job.request_closed follows when the request ends.
final class JobChangedEvent extends CourierEvent {
  JobChangedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobChangedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.changed';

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
  final JobChangedData data;
}

/// `job.cancelled`: Your job was cancelled.
///
/// Sent when: the customer or Waysdrop cancels, or a failed pickup leaves nothing to deliver.
final class JobCancelledEvent extends CourierEvent {
  JobCancelledEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobCancelledData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.cancelled';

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
  final JobCancelledData data;
}

/// `job.completed`: Your job is over.
///
/// Sent when: the last stop ends.
final class JobCompletedEvent extends CourierEvent {
  JobCompletedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(JobCompletedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'job.completed';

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
  final JobCompletedData data;
}

/// `rider.updated`: A rider or an invitation changed.
///
/// Sent when: an invitation is made, answered, withdrawn or runs out; a rider leaves or is removed; or their vehicle changes.
final class RiderUpdatedEvent extends CourierEvent {
  RiderUpdatedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(RiderUpdatedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'rider.updated';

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
  final RiderUpdatedData data;
}

/// `vehicle.updated`: A vehicle changed.
///
/// Sent when: a vehicle is added, changed, given to a rider, taken back or removed, or Waysdrop staff block it or allow it again.
final class VehicleUpdatedEvent extends CourierEvent {
  VehicleUpdatedEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(read(json, 'data', asMap), 'object',
            objectOf(VehicleUpdatedData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'vehicle.updated';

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
  final VehicleUpdatedData data;
}

/// `ping`: A test event.
///
/// Sent when: the owner sends a test event to an address on the courier website. `livemode` follows the address: true for a live one, false for a test one. No job changed. Answer with any 2xx.
final class PingEvent extends CourierEvent {
  PingEvent._(super.json)
      : id = read(json, 'id', asString),
        apiVersion = read(json, 'apiVersion', asString),
        createdAt = read(json, 'createdAt', asTime),
        livemode = read(json, 'livemode', asBool),
        accountId = read(read(json, 'account', asMap), 'id', asString),
        sequence = read(json, 'sequence', asInt),
        data = read(
            read(json, 'data', asMap), 'object', objectOf(PingData.fromJson)),
        super._();

  @override
  final String id;

  @override
  String get type => 'ping';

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
  final PingData data;
}

/// A type this version does not know, such as one of a newer API. Do nothing
/// with it and answer 2xx.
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

/// What a `job.requested` event says: its `data.object`.
final class JobRequestedData {
  JobRequestedData._(
    this.json, {
    required this.id,
    required this.status,
    required this.offers,
    required this.expiresAt,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobRequestedData.fromJson(Map<String, dynamic> json) =>
      JobRequestedData._(
        json,
        id: read(json, 'id', asString),
        status: read(json, 'status', JobStatus._read),
        offers: read(json, 'offers', listOf(objectOf(EventOffer.fromJson))),
        expiresAt: read(json, 'expiresAt', asTime),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// The `status` of the API.
  final JobStatus status;

  /// The riders of the company who can take it now. A newer job.requested for the same job replaces this list.
  final List<EventOffer> offers;

  /// The last of these deadlines.
  final DateTime expiresAt;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'status': status,
        'offers': [for (final item in offers) item.toJson()],
        'expiresAt': expiresAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// Part of an answer.
final class EventOffer {
  EventOffer._(
    this.json, {
    required this.riderId,
    required this.expiresAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory EventOffer.fromJson(Map<String, dynamic> json) => EventOffer._(
        json,
        riderId: read(json, 'riderId', asString),
        expiresAt: read(json, 'expiresAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// A rider who can take it.
  final String riderId;

  /// Answer before this.
  final DateTime expiresAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'expiresAt': expiresAt.toUtc().toIso8601String(),
      };
}

/// What a `job.request_closed` event says: its `data.object`.
final class JobRequestClosedData {
  JobRequestClosedData._(
    this.json, {
    required this.id,
    required this.closeReason,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobRequestClosedData.fromJson(Map<String, dynamic> json) =>
      JobRequestClosedData._(
        json,
        id: read(json, 'id', asString),
        closeReason: read(json, 'closeReason', JobCloseReason._read),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// TAKEN: another company or rider has it. EXPIRED: nobody answered in time; sent when the next round of offers starts, not at the exact minute. DECLINED: your riders declined. CLOSED: it was cancelled, or changed so that your riders cannot take it.
  final JobCloseReason closeReason;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'closeReason': closeReason,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// TAKEN: another company or rider has it. EXPIRED: nobody answered in time; sent when the next round of offers starts, not at the exact minute. DECLINED: your riders declined. CLOSED: it was cancelled, or changed so that your riders cannot take it.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobCloseReason._(String value) implements String {
  /// `TAKEN`
  static const taken = JobCloseReason._('TAKEN');

  /// `EXPIRED`
  static const expired = JobCloseReason._('EXPIRED');

  /// `DECLINED`
  static const declined = JobCloseReason._('DECLINED');

  /// `CLOSED`
  static const closed = JobCloseReason._('CLOSED');

  /// Every value this version of the SDK knows.
  static const values = [taken, expired, declined, closed];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static JobCloseReason _read(Object? value) =>
      JobCloseReason._(asString(value));
}

/// What a `job.assigned` event says: its `data.object`.
final class JobAssignedData {
  JobAssignedData._(
    this.json, {
    required this.id,
    required this.status,
    required this.riderId,
    required this.previousRiderId,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobAssignedData.fromJson(Map<String, dynamic> json) =>
      JobAssignedData._(
        json,
        id: read(json, 'id', asString),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', asString),
        previousRiderId: read(json, 'previousRiderId', nullable(asString)),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// Where the job is now.
  final JobStatus status;

  /// The rider who has the job.
  final String riderId;

  /// The rider of yours who had it before. Null: it is new to your company.
  final String? previousRiderId;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'status': status,
        'riderId': riderId,
        'previousRiderId': previousRiderId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// What a `job.unassigned` event says: its `data.object`.
final class JobUnassignedData {
  JobUnassignedData._(
    this.json, {
    required this.id,
    required this.previousRiderId,
    required this.reason,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobUnassignedData.fromJson(Map<String, dynamic> json) =>
      JobUnassignedData._(
        json,
        id: read(json, 'id', asString),
        previousRiderId: read(json, 'previousRiderId', asString),
        reason: read(json, 'reason', JobUnassignedReason._read),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// The rider of yours who had it.
  final String previousRiderId;

  /// HANDED_OVER: given to a rider outside your company. OTHER: reserved, nothing sends it today. Handle it, and any reason you don't know, the same way: the job is no longer yours.
  final JobUnassignedReason reason;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'previousRiderId': previousRiderId,
        'reason': reason,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// HANDED_OVER: given to a rider outside your company. OTHER: reserved, nothing sends it today. Handle it, and any reason you don't know, the same way: the job is no longer yours.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobUnassignedReason._(String value) implements String {
  /// `HANDED_OVER`
  static const handedOver = JobUnassignedReason._('HANDED_OVER');

  /// `OTHER`
  static const other = JobUnassignedReason._('OTHER');

  /// Every value this version of the SDK knows.
  static const values = [handedOver, other];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static JobUnassignedReason _read(Object? value) =>
      JobUnassignedReason._(asString(value));
}

/// What a `job.changed` event says: its `data.object`.
final class JobChangedData {
  JobChangedData._(
    this.json, {
    required this.id,
    required this.status,
    required this.riderId,
    required this.changes,
    required this.expiresAt,
    required this.stops,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobChangedData.fromJson(Map<String, dynamic> json) =>
      JobChangedData._(
        json,
        id: read(json, 'id', asString),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', nullable(asString)),
        changes: read(json, 'changes', listOf(JobChange._read)),
        expiresAt: read(json, 'expiresAt', nullable(asTime)),
        stops: read(json, 'stops', listOf(objectOf(EventStop.fromJson))),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// Where the job is now. ASSIGNING: still a request. A final state comes here only with TRIP_PAY_REVIEW.
  final JobStatus status;

  /// The rider who has the job. Null for a request, or while the job rests at a sorting centre, between two riders.
  final String? riderId;

  /// What changed. For PAY, read the job. PAYMENT_MISSED: you accepted, the customer did not pay in time, and the request is open again. The rider who accepted can't accept it again; another rider of yours can, while the job lists them in offers. A collection sends separate STOPS and STATUS events. TRIP_PAY_REVIEW: staff decided about the pay of a failed pickup or drop-off; read the job. This one can come after the job is over.
  final List<JobChange> changes;

  /// Answer the request before this. Null for a job.
  final DateTime? expiresAt;

  /// Every stop, in visiting order.
  final List<EventStop> stops;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'status': status,
        'riderId': riderId,
        'changes': changes,
        'expiresAt': switch (expiresAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'stops': [for (final item in stops) item.toJson()],
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// One of: `STATUS`, `STOPS`, `PAY`, `EXPIRES_AT`, `PAYMENT_MISSED`, `TRIP_PAY_REVIEW`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const JobChange._(String value) implements String {
  /// `STATUS`
  static const status = JobChange._('STATUS');

  /// `STOPS`
  static const stops = JobChange._('STOPS');

  /// `PAY`
  static const pay = JobChange._('PAY');

  /// `EXPIRES_AT`
  static const expiresAt = JobChange._('EXPIRES_AT');

  /// `PAYMENT_MISSED`
  static const paymentMissed = JobChange._('PAYMENT_MISSED');

  /// `TRIP_PAY_REVIEW`
  static const tripPayReview = JobChange._('TRIP_PAY_REVIEW');

  /// Every value this version of the SDK knows.
  static const values = [
    status,
    stops,
    pay,
    expiresAt,
    paymentMissed,
    tripPayReview
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static JobChange _read(Object? value) => JobChange._(asString(value));
}

/// One stop, as an event tells it.
final class EventStop {
  EventStop._(
    this.json, {
    required this.id,
    required this.kind,
    required this.position,
    required this.status,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory EventStop.fromJson(Map<String, dynamic> json) => EventStop._(
        json,
        id: read(json, 'id', asString),
        kind: read(json, 'kind', StopKind._read),
        position: read(json, 'position', nullable(asInt)),
        status: read(json, 'status', StopStatus._read),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The stop.
  final String id;

  /// What happens there.
  final StopKind kind;

  /// Its place in the route. Null when skipped or cancelled.
  final int? position;

  /// Where it is now.
  final StopStatus status;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'position': position,
        'status': status,
      };
}

/// What a `job.cancelled` event says: its `data.object`.
final class JobCancelledData {
  JobCancelledData._(
    this.json, {
    required this.id,
    required this.status,
    required this.riderId,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobCancelledData.fromJson(Map<String, dynamic> json) =>
      JobCancelledData._(
        json,
        id: read(json, 'id', asString),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', nullable(asString)),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// The `status` of the API.
  final JobStatus status;

  /// The rider who had it. Tell them to stop. Null when the job was resting at a sorting centre, between two riders.
  final String? riderId;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'status': status,
        'riderId': riderId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// What a `job.completed` event says: its `data.object`.
final class JobCompletedData {
  JobCompletedData._(
    this.json, {
    required this.id,
    required this.status,
    required this.riderId,
    required this.stops,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory JobCompletedData.fromJson(Map<String, dynamic> json) =>
      JobCompletedData._(
        json,
        id: read(json, 'id', asString),
        status: read(json, 'status', JobStatus._read),
        riderId: read(json, 'riderId', asString),
        stops: read(json, 'stops', listOf(objectOf(EventStop.fromJson))),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The job. Read it with GET /api/courier/jobs/{id}.
  final String id;

  /// DELIVERED: everything. PARTIALLY_DELIVERED: some of it. RETURNED: all went back to the sender.
  final JobStatus status;

  /// The rider who did it.
  final String riderId;

  /// Every stop, in visiting order.
  final List<EventStop> stops;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'job',
        'id': id,
        'status': status,
        'riderId': riderId,
        'stops': [for (final item in stops) item.toJson()],
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// What a `rider.updated` event says: its `data.object`.
final class RiderUpdatedData {
  RiderUpdatedData._(
    this.json, {
    required this.id,
    required this.riderId,
    required this.invitationId,
    required this.status,
    required this.vehicleId,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory RiderUpdatedData.fromJson(Map<String, dynamic> json) =>
      RiderUpdatedData._(
        json,
        id: read(json, 'id', asString),
        riderId: read(json, 'riderId', nullable(asString)),
        invitationId: read(json, 'invitationId', nullable(asString)),
        status: read(json, 'status', RiderStatus._read),
        vehicleId: read(json, 'vehicleId', nullable(asString)),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The rider's id, or the invitation's while nobody has accepted.
  final String id;

  /// The rider, for every other call. Null until they accept.
  final String? riderId;

  /// The invitation. Null for the owner.
  final String? invitationId;

  /// Where they are with the company.
  final RiderStatus status;

  /// The vehicle they ride. Null: none.
  final String? vehicleId;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'rider',
        'id': id,
        'riderId': riderId,
        'invitationId': invitationId,
        'status': status,
        'vehicleId': vehicleId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// Where a rider is with your company.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const RiderStatus._(String value) implements String {
  /// Invited, not answered. Next: `ACTIVE`, `DECLINED` or `EXPIRED`. Do: ask them to open the app
  static const pending = RiderStatus._('PENDING');

  /// On your team; can get jobs. Next: `DETACHED`
  static const active = RiderStatus._('ACTIVE');

  /// Said no. Final. Do: invite again if you agree with them
  static const declined = RiderStatus._('DECLINED');

  /// 7 days passed, or you withdrew it or invited them again. Final. Do: invite again
  static const expired = RiderStatus._('EXPIRED');

  /// Left or was removed. Final
  static const detached = RiderStatus._('DETACHED');

  /// Every value this version of the SDK knows.
  static const values = [pending, active, declined, expired, detached];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static RiderStatus _read(Object? value) => RiderStatus._(asString(value));
}

/// What a `vehicle.updated` event says: its `data.object`.
final class VehicleUpdatedData {
  VehicleUpdatedData._(
    this.json, {
    required this.id,
    required this.typeId,
    required this.status,
    required this.approval,
    required this.riderId,
    required this.removed,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehicleUpdatedData.fromJson(Map<String, dynamic> json) =>
      VehicleUpdatedData._(
        json,
        id: read(json, 'id', asString),
        typeId: read(json, 'typeId', asString),
        status: read(json, 'status', VehicleStatus._read),
        approval: read(json, 'approval', VehicleApproval._read),
        riderId: read(json, 'riderId', nullable(asString)),
        removed: read(json, 'removed', asBool),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The vehicle.
  final String id;

  /// What kind it is.
  final String typeId;

  /// Whether it can work.
  final VehicleStatus status;

  /// VERIFIED unless Waysdrop staff blocked it (UNVERIFIED).
  final VehicleApproval approval;

  /// Who rides it. Null: nobody.
  final String? riderId;

  /// True: you removed it.
  final bool removed;

  /// When this happened.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'vehicle',
        'id': id,
        'typeId': typeId,
        'status': status,
        'approval': approval,
        'riderId': riderId,
        'removed': removed,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// Whether the vehicle can work. You set it.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const VehicleStatus._(String value) implements String {
  /// Can work. The only one that gets jobs
  static const available = VehicleStatus._('AVAILABLE');

  /// Not in use
  static const unavailable = VehicleStatus._('UNAVAILABLE');

  /// Being repaired
  static const inRepair = VehicleStatus._('IN_REPAIR');

  /// Broken
  static const faulty = VehicleStatus._('FAULTY');

  /// Every value this version of the SDK knows.
  static const values = [available, unavailable, inRepair, faulty];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static VehicleStatus _read(Object? value) => VehicleStatus._(asString(value));
}

/// Whether Waysdrop allows the vehicle. You can't set it. A vehicle you add is `VERIFIED` at once, and changing it does not alter this.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const VehicleApproval._(String value) implements String {
  /// Allowed; it can get jobs
  static const verified = VehicleApproval._('VERIFIED');

  /// Waysdrop staff blocked it. It gets no new jobs until they allow it again. Do: contact support
  static const unverified = VehicleApproval._('UNVERIFIED');

  /// Every value this version of the SDK knows.
  static const values = [verified, unverified];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static VehicleApproval _read(Object? value) =>
      VehicleApproval._(asString(value));
}

/// What a `ping` event says: its `data.object`.
final class PingData {
  PingData._(
    this.json, {
    required this.id,
    required this.message,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory PingData.fromJson(Map<String, dynamic> json) => PingData._(
        json,
        id: read(json, 'id', asString),
        message: read(json, 'message', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The `id` of the API.
  final String id;

  /// The `message` of the API.
  final String message;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'object': 'ping',
        'id': id,
        'message': message,
      };
}

/// Only riders with this status. Default `ACTIVE`.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const RiderStatusFilter._(String value) implements String {
  /// `PENDING`
  static const pending = RiderStatusFilter._('PENDING');

  /// `ACTIVE`
  static const active = RiderStatusFilter._('ACTIVE');

  /// `DECLINED`
  static const declined = RiderStatusFilter._('DECLINED');

  /// `EXPIRED`
  static const expired = RiderStatusFilter._('EXPIRED');

  /// Every value this version of the SDK knows.
  static const values = [pending, active, declined, expired];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// A rider, or an invitation nobody accepted yet.
class Rider {
  Rider._(
    this.json, {
    required this.id,
    required this.invitationId,
    required this.status,
    required this.role,
    required this.name,
    required this.title,
    required this.vehicleId,
    required this.activeJobIds,
    required this.lastSeenAt,
    required this.inviteExpiresAt,
    required this.createdAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Rider.fromJson(Map<String, dynamic> json) => Rider._(
        json,
        id: read(json, 'id', nullable(asString)),
        invitationId: read(json, 'invitationId', nullable(asString)),
        status: read(json, 'status', RiderStatus._read),
        role: read(json, 'role', RiderRole._read),
        name: read(json, 'name', nullable(asString)),
        title: read(json, 'title', nullable(asString)),
        vehicleId: read(json, 'vehicleId', nullable(asString)),
        activeJobIds: read(json, 'activeJobIds', listOf(asString)),
        lastSeenAt: read(json, 'lastSeenAt', nullable(asTime)),
        inviteExpiresAt: read(json, 'inviteExpiresAt', nullable(asTime)),
        createdAt: read(json, 'createdAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The rider. This is the `riderId` in every other call. Null until they accept the invitation.
  final String? id;

  /// The invitation. It stays after they accept, so you can match the two. Null for the owner.
  final String? invitationId;

  /// Where they are with your company.
  final RiderStatus status;

  /// `OWNER`: the company owner, who can ride too. `MEMBER`: everyone else.
  final RiderRole role;

  /// Their name on Waysdrop, or the one you invited. Null when you gave none.
  final String? name;

  /// Job title in your company. Null for the owner.
  final String? title;

  /// The vehicle they ride. Null: none, so they get no jobs.
  final String? vehicleId;

  /// Jobs they have now.
  final List<String> activeJobIds;

  /// When we last got a position. Null: not in the last 24 hours, so they get no requests.
  final DateTime? lastSeenAt;

  /// When the invitation ends. Null unless `PENDING`.
  final DateTime? inviteExpiresAt;

  /// When they were invited or joined.
  final DateTime createdAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'invitationId': invitationId,
        'status': status,
        'role': role,
        'name': name,
        'title': title,
        'vehicleId': vehicleId,
        'activeJobIds': activeJobIds,
        'lastSeenAt': switch (lastSeenAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'inviteExpiresAt': switch (inviteExpiresAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'createdAt': createdAt.toUtc().toIso8601String(),
      };
}

/// `OWNER`: the company owner, who can ride too. `MEMBER`: everyone else.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const RiderRole._(String value) implements String {
  /// `OWNER`
  static const owner = RiderRole._('OWNER');

  /// `MEMBER`
  static const member = RiderRole._('MEMBER');

  /// Every value this version of the SDK knows.
  static const values = [owner, member];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static RiderRole _read(Object? value) => RiderRole._(asString(value));
}

/// Who to invite. At least a phone or an email.
final class InviteRiderRequest {
  /// Give what the call needs; leave the rest out.
  const InviteRiderRequest({
    required this.name,
    this.phone,
    this.email,
    this.title,
  });

  /// Their name, for your list.
  final String name;

  /// With country code. They must have verified this number on Waysdrop.
  final String? phone;

  /// They must have verified this address on Waysdrop.
  final String? email;

  /// Job title. Left out: `Employee`.
  final String? title;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'name': name,
        if (phone case final value?) 'phone': value,
        if (email case final value?) 'email': value,
        if (title case final value?) 'title': value,
      };
}

/// The invitation you sent, and whether we tell them about it.
final class InvitedRider extends Rider {
  InvitedRider._(
    super.json, {
    required super.id,
    required super.invitationId,
    required super.status,
    required super.role,
    required super.name,
    required super.title,
    required super.vehicleId,
    required super.activeJobIds,
    required super.lastSeenAt,
    required super.inviteExpiresAt,
    required super.createdAt,
    required this.notice,
  }) : super._();

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory InvitedRider.fromJson(Map<String, dynamic> json) => InvitedRider._(
        json,
        id: read(json, 'id', nullable(asString)),
        invitationId: read(json, 'invitationId', nullable(asString)),
        status: read(json, 'status', RiderStatus._read),
        role: read(json, 'role', RiderRole._read),
        name: read(json, 'name', nullable(asString)),
        title: read(json, 'title', nullable(asString)),
        vehicleId: read(json, 'vehicleId', nullable(asString)),
        activeJobIds: read(json, 'activeJobIds', listOf(asString)),
        lastSeenAt: read(json, 'lastSeenAt', nullable(asTime)),
        inviteExpiresAt: read(json, 'inviteExpiresAt', nullable(asTime)),
        createdAt: read(json, 'createdAt', asTime),
        notice: read(json, 'notice', InvitationNotice._read),
      );

  /// Whether we tell them. It never tells whether the phone or email has a Waysdrop account.
  final InvitationNotice notice;

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'invitationId': invitationId,
        'status': status,
        'role': role,
        'name': name,
        'title': title,
        'vehicleId': vehicleId,
        'activeJobIds': activeJobIds,
        'lastSeenAt': switch (lastSeenAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'inviteExpiresAt': switch (inviteExpiresAt) {
          null => null,
          final value => value.toUtc().toIso8601String()
        },
        'createdAt': createdAt.toUtc().toIso8601String(),
        'notice': notice,
      };
}

/// Whether we tell a rider about your invitation. It never tells whether the phone or email has a Waysdrop account.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const InvitationNotice._(String value) implements String {
  /// We are emailing them
  static const email = InvitationNotice._('EMAIL');

  /// No email this time, for example when they had one today. Do: tell them yourself
  static const noEmail = InvitationNotice._('NO_EMAIL');

  /// We do not text phone numbers. Do: tell them yourself
  static const phoneOnly = InvitationNotice._('PHONE_ONLY');

  /// Every value this version of the SDK knows.
  static const values = [email, noEmail, phoneOnly];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static InvitationNotice _read(Object? value) =>
      InvitationNotice._(asString(value));
}

/// What changes.
final class UpdateRiderRequest {
  /// Give what the call needs; leave the rest out.
  const UpdateRiderRequest({
    required this.title,
  });

  /// New job title.
  final String title;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'title': title,
      };
}

/// Done.
final class RemovedRider {
  RemovedRider._(
    this.json, {
    required this.id,
    required this.invitationId,
    required this.status,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory RemovedRider.fromJson(Map<String, dynamic> json) => RemovedRider._(
        json,
        id: read(json, 'id', nullable(asString)),
        invitationId: read(json, 'invitationId', nullable(asString)),
        status: read(json, 'status', RiderStatus._read),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The rider. Null for a withdrawn invitation.
  final String? id;

  /// The invitation, when there was one.
  final String? invitationId;

  /// `DETACHED`, or `EXPIRED` for a withdrawn invitation.
  final RiderStatus status;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'invitationId': invitationId,
        'status': status,
      };
}

/// Many riders in one call.
final class RiderLocationsRequest {
  /// Give what the call needs; leave the rest out.
  const RiderLocationsRequest({
    required this.locations,
  });

  /// 1 to 100 entries, each rider once.
  final List<RiderLocationEntry> locations;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'locations': [for (final item in locations) item.toJson()],
      };
}

/// One rider.
final class RiderLocationEntry {
  /// Give what the call needs; leave the rest out.
  const RiderLocationEntry({
    required this.riderId,
    required this.lat,
    required this.lon,
    this.accuracyM,
    this.capturedAt,
    this.mocked,
  });

  /// The rider this is about. Required: we never guess it from the key.
  final String riderId;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lon;

  /// How exact it is, in metres, as the phone says. Left out: unknown, and no accuracy is counted in your favour.
  final double? accuracyM;

  /// When the phone measured it. At most 2 minutes ago in a stop call, 60 seconds in `sendRiderLocations`, and never in the future. Left out: now.
  final DateTime? capturedAt;

  /// True when the phone says the position is simulated. Always pass it on when you know it. Left out: false.
  final bool? mocked;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'lat': lat,
        'lon': lon,
        if (accuracyM case final value?) 'accuracyM': value,
        if (capturedAt case final value?)
          'capturedAt': value.toUtc().toIso8601String(),
        if (mocked case final value?) 'mocked': value,
      };
}

/// One result per entry, in your order.
final class RiderLocationsResult {
  RiderLocationsResult._(
    this.json, {
    required this.results,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory RiderLocationsResult.fromJson(Map<String, dynamic> json) =>
      RiderLocationsResult._(
        json,
        results: read(
            json, 'results', listOf(objectOf(RiderLocationResult.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The results.
  final List<RiderLocationResult> results;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'results': [for (final item in results) item.toJson()],
      };
}

/// One result.
final class RiderLocationResult {
  RiderLocationResult._(
    this.json, {
    required this.riderId,
    required this.saved,
    required this.reason,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory RiderLocationResult.fromJson(Map<String, dynamic> json) =>
      RiderLocationResult._(
        json,
        riderId: read(json, 'riderId', asString),
        saved: read(json, 'saved', asBool),
        reason: read(json, 'reason', nullable(LocationRefusal._read)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The rider.
  final String riderId;

  /// True: this is their position now.
  final bool saved;

  /// Why it was not saved. `RIDER_NOT_FOUND`: not a rider of yours; stop sending it. `TOO_SOON`: less than half a second after the last one. `TOO_OLD`: `capturedAt` is over 60 seconds old or in the future; check your clock. `PHONE_USED`: the rider's own Waysdrop app sent one in the last 60 seconds, and that counts. `NOT_USED`: we could not trust it. After the last four, send the next one as usual. Null when saved.
  final LocationRefusal? reason;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'riderId': riderId,
        'saved': saved,
        'reason': reason,
      };
}

/// Why it was not saved. `RIDER_NOT_FOUND`: not a rider of yours; stop sending it. `TOO_SOON`: less than half a second after the last one. `TOO_OLD`: `capturedAt` is over 60 seconds old or in the future; check your clock. `PHONE_USED`: the rider's own Waysdrop app sent one in the last 60 seconds, and that counts. `NOT_USED`: we could not trust it. After the last four, send the next one as usual. Null when saved.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const LocationRefusal._(String value) implements String {
  /// `RIDER_NOT_FOUND`
  static const riderNotFound = LocationRefusal._('RIDER_NOT_FOUND');

  /// `TOO_SOON`
  static const tooSoon = LocationRefusal._('TOO_SOON');

  /// `TOO_OLD`
  static const tooOld = LocationRefusal._('TOO_OLD');

  /// `PHONE_USED`
  static const phoneUsed = LocationRefusal._('PHONE_USED');

  /// `NOT_USED`
  static const notUsed = LocationRefusal._('NOT_USED');

  /// Every value this version of the SDK knows.
  static const values = [riderNotFound, tooSoon, tooOld, phoneUsed, notUsed];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static LocationRefusal _read(Object? value) =>
      LocationRefusal._(asString(value));
}

/// A vehicle of your company.
final class Vehicle {
  Vehicle._(
    this.json, {
    required this.id,
    required this.type,
    required this.riderId,
    required this.status,
    required this.approval,
    required this.registrationNumber,
    required this.vin,
    required this.make,
    required this.model,
    required this.year,
    required this.colour,
    required this.imageUrl,
    required this.papers,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle._(
        json,
        id: read(json, 'id', asString),
        type: read(json, 'type', objectOf(VehicleTypeRef.fromJson)),
        riderId: read(json, 'riderId', nullable(asString)),
        status: read(json, 'status', VehicleStatus._read),
        approval: read(json, 'approval', VehicleApproval._read),
        registrationNumber:
            read(json, 'registrationNumber', nullable(asString)),
        vin: read(json, 'vin', nullable(asString)),
        make: read(json, 'make', nullable(asString)),
        model: read(json, 'model', nullable(asString)),
        year: read(json, 'year', nullable(asString)),
        colour: read(json, 'colour', nullable(asString)),
        imageUrl: read(json, 'imageUrl', asString),
        papers: read(json, 'papers', listOf(objectOf(VehiclePaper.fromJson))),
        createdAt: read(json, 'createdAt', asTime),
        updatedAt: read(json, 'updatedAt', asTime),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The vehicle.
  final String id;

  /// What it is.
  final VehicleTypeRef type;

  /// Who rides it. Null: nobody.
  final String? riderId;

  /// Whether it can work.
  final VehicleStatus status;

  /// `VERIFIED` unless Waysdrop staff blocked it.
  final VehicleApproval approval;

  /// Number plate. Null when not given.
  final String? registrationNumber;

  /// Chassis number. Null when not given.
  final String? vin;

  /// Maker. Null when not given.
  final String? make;

  /// Model. Null when not given.
  final String? model;

  /// Year made. Null when not given.
  final String? year;

  /// Colour. Null when not given.
  final String? colour;

  /// A photo of it.
  final String imageUrl;

  /// Its papers. Empty: none known.
  final List<VehiclePaper> papers;

  /// When it was added.
  final DateTime createdAt;

  /// The last change.
  final DateTime updatedAt;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.toJson(),
        'riderId': riderId,
        'status': status,
        'approval': approval,
        'registrationNumber': registrationNumber,
        'vin': vin,
        'make': make,
        'model': model,
        'year': year,
        'colour': colour,
        'imageUrl': imageUrl,
        'papers': [for (final item in papers) item.toJson()],
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };
}

/// What it is.
final class VehicleTypeRef {
  VehicleTypeRef._(
    this.json, {
    required this.id,
    required this.name,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehicleTypeRef.fromJson(Map<String, dynamic> json) =>
      VehicleTypeRef._(
        json,
        id: read(json, 'id', asString),
        name: read(json, 'name', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// From `listVehicleTypes`.
  final String id;

  /// Its name.
  final String name;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}

/// One paper of a vehicle. The file is never shown.
final class VehiclePaper {
  VehiclePaper._(
    this.json, {
    required this.paper,
    required this.onFile,
    required this.expiresOn,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehiclePaper.fromJson(Map<String, dynamic> json) => VehiclePaper._(
        json,
        paper: read(json, 'paper', PaperKind._read),
        onFile: read(json, 'onFile', asBool),
        expiresOn: read(json, 'expiresOn', nullable(asString)),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Which paper.
  final PaperKind paper;

  /// True: we have it.
  final bool onFile;

  /// The date on it. After that date the vehicle can lose jobs that need it. Null when nobody said.
  final String? expiresOn;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'paper': paper,
        'onFile': onFile,
        'expiresOn': expiresOn,
      };
}

/// Which paper.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const PaperKind._(String value) implements String {
  /// `VEHICLE_INSURANCE`
  static const vehicleInsurance = PaperKind._('VEHICLE_INSURANCE');

  /// `VEHICLE_LICENSE`
  static const vehicleLicense = PaperKind._('VEHICLE_LICENSE');

  /// `DRIVER_LICENSE`
  static const driverLicense = PaperKind._('DRIVER_LICENSE');

  /// `RIDERS_CARD`
  static const ridersCard = PaperKind._('RIDERS_CARD');

  /// `HACKNEY_PERMIT`
  static const hackneyPermit = PaperKind._('HACKNEY_PERMIT');

  /// `CMR_PAPER`
  static const cmrPaper = PaperKind._('CMR_PAPER');

  /// `NURTW_MEMBERSHIP_CARD`
  static const nurtwMembershipCard = PaperKind._('NURTW_MEMBERSHIP_CARD');

  /// Every value this version of the SDK knows.
  static const values = [
    vehicleInsurance,
    vehicleLicense,
    driverLicense,
    ridersCard,
    hackneyPermit,
    cmrPaper,
    nurtwMembershipCard
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);

  static PaperKind _read(Object? value) => PaperKind._(asString(value));
}

/// The new vehicle.
final class AddVehicleRequest {
  /// Give what the call needs; leave the rest out.
  const AddVehicleRequest({
    required this.typeId,
    this.registrationNumber,
    this.vin,
    this.make,
    this.model,
    required this.year,
    this.colour,
    required this.imageUrl,
    required this.status,
  });

  /// From `listVehicleTypes`.
  final String typeId;

  /// Number plate.
  final String? registrationNumber;

  /// Chassis number.
  final String? vin;

  /// Maker.
  final String? make;

  /// Model.
  final String? model;

  /// Year made, 4 digits.
  final String year;

  /// Colour.
  final String? colour;

  /// A photo: the `imageUrl` from `uploadVehiclePhoto`.
  final String imageUrl;

  /// Whether it can work.
  final VehicleStatus status;

  /// The body as it is sent.
  Map<String, dynamic> toJson() => {
        'typeId': typeId,
        if (registrationNumber case final value?) 'registrationNumber': value,
        if (vin case final value?) 'vin': value,
        if (make case final value?) 'make': value,
        if (model case final value?) 'model': value,
        'year': year,
        if (colour case final value?) 'colour': value,
        'imageUrl': imageUrl,
        'status': status,
      };
}

/// Every kind.
final class VehicleTypeList {
  VehicleTypeList._(
    this.json, {
    required this.items,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehicleTypeList.fromJson(Map<String, dynamic> json) =>
      VehicleTypeList._(
        json,
        items: read(json, 'items', listOf(objectOf(VehicleType.fromJson))),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// All of them, by name. No pages.
  final List<VehicleType> items;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'items': [for (final item in items) item.toJson()],
      };
}

/// A kind of vehicle.
final class VehicleType {
  VehicleType._(
    this.json, {
    required this.id,
    required this.name,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehicleType.fromJson(Map<String, dynamic> json) => VehicleType._(
        json,
        id: read(json, 'id', asString),
        name: read(json, 'name', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Send it as `typeId`.
  final String id;

  /// Its name.
  final String name;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };
}

/// One photo.
final class UploadVehiclePhotoRequest {
  /// What to upload.
  const UploadVehiclePhotoRequest({
    required this.file,
  });

  /// The photo: JPG, PNG, WebP or AVIF, up to 9 MB.
  final CourierFile file;

  /// The text fields of the form. The file goes after them.
  Map<String, String> toFields() => {};
}

/// A stored photo.
final class VehiclePhoto {
  VehiclePhoto._(
    this.json, {
    required this.imageUrl,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory VehiclePhoto.fromJson(Map<String, dynamic> json) => VehiclePhoto._(
        json,
        imageUrl: read(json, 'imageUrl', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Send it as `imageUrl`. Anyone with this address can see the photo.
  final String imageUrl;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'imageUrl': imageUrl,
      };
}

/// Only what changes. A field you leave out stays as it is.
final class UpdateVehicleRequest {
  /// Give what the call needs; leave the rest out.
  const UpdateVehicleRequest({
    this.registrationNumber,
    this.vin,
    this.make,
    this.model,
    this.year,
    this.colour,
    this.imageUrl,
    this.status,
    this.riderId,
    this.clearRiderId = false,
  });

  /// Number plate.
  final String? registrationNumber;

  /// Chassis number.
  final String? vin;

  /// Maker.
  final String? make;

  /// Model.
  final String? model;

  /// Year made, 4 digits.
  final String? year;

  /// Colour.
  final String? colour;

  /// A photo: the `imageUrl` from `uploadVehiclePhoto`.
  final String? imageUrl;

  /// Whether it can work.
  final VehicleStatus? status;

  /// Who rides it. Null takes it back from its rider.
  final String? riderId;

  /// True sends `riderId: null`.
  final bool clearRiderId;

  /// The body as it is sent.
  Map<String, dynamic> toJson() {
    if (clearRiderId && riderId != null) {
      throw ArgumentError('Give riderId or clearRiderId, not both.');
    }
    return {
      if (registrationNumber case final value?) 'registrationNumber': value,
      if (vin case final value?) 'vin': value,
      if (make case final value?) 'make': value,
      if (model case final value?) 'model': value,
      if (year case final value?) 'year': value,
      if (colour case final value?) 'colour': value,
      if (imageUrl case final value?) 'imageUrl': value,
      if (status case final value?) 'status': value,
      if (clearRiderId)
        'riderId': null
      else if (riderId case final value?)
        'riderId': value,
    };
  }
}

/// Done.
final class RemovedVehicle {
  RemovedVehicle._(
    this.json, {
    required this.id,
    required this.removed,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory RemovedVehicle.fromJson(Map<String, dynamic> json) =>
      RemovedVehicle._(
        json,
        id: read(json, 'id', asString),
        removed: read(json, 'removed', asBool),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// The vehicle.
  final String id;

  /// Always true.
  final bool removed;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'id': id,
        'removed': removed,
      };
}

/// Why a drop-off cannot be failed yet (`details.refusal`).
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const StopFailRefusal._(String value) implements String {
  /// Arrive first
  static const notArrived = StopFailRefusal._('NOT_ARRIVED');

  /// The location you sent is not at the stop
  static const reportedTooFar = StopFailRefusal._('REPORTED_TOO_FAR');

  /// We have no position of the rider: send the location again
  static const noLiveLocation = StopFailRefusal._('NO_LIVE_LOCATION');

  /// Our last position is over 2 minutes old: send a new one
  static const staleLiveLocation = StopFailRefusal._('STALE_LIVE_LOCATION');

  /// The position is marked as simulated
  static const mockLocation = StopFailRefusal._('MOCK_LOCATION');

  /// The position is not exact enough (over 100 m)
  static const lowAccuracy = StopFailRefusal._('LOW_ACCURACY');

  /// Our last position is not at the stop
  static const liveTooFar = StopFailRefusal._('LIVE_TOO_FAR');

  /// Wait until `details.canFailAt`
  static const waitLonger = StopFailRefusal._('WAIT_LONGER');

  /// Every value this version of the SDK knows.
  static const values = [
    notArrived,
    reportedTooFar,
    noLiveLocation,
    staleLiveLocation,
    mockLocation,
    lowAccuracy,
    liveTooFar,
    waitLonger
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// Why a rider cannot take the job or vehicle.
///
/// It is the text of the API itself. A newer API can send a value that is not listed here, so a `switch` needs a default branch.
extension type const RiderIneligibleReason._(String value) implements String {
  /// Has a job already
  static const courierBusy = RiderIneligibleReason._('COURIER_BUSY');

  /// Their account is not active
  static const profileNotActive = RiderIneligibleReason._('PROFILE_NOT_ACTIVE');

  /// They or the company are suspended or not verified
  static const accountNotInGoodStanding =
      RiderIneligibleReason._('ACCOUNT_NOT_IN_GOOD_STANDING');

  /// They switched job requests off in the app
  static const matchingOff = RiderIneligibleReason._('MATCHING_OFF');

  /// No vehicle that is `AVAILABLE`, not blocked, and of a type the job allows
  static const noEligibleVehicle =
      RiderIneligibleReason._('NO_ELIGIBLE_VEHICLE');

  /// A vehicle paper is past its date
  static const papersExpired = RiderIneligibleReason._('PAPERS_EXPIRED');

  /// They do not carry this kind of goods
  static const missingPackageTypes =
      RiderIneligibleReason._('MISSING_PACKAGE_TYPES');

  /// They cannot take pay-on-delivery jobs
  static const payOnDeliveryOff =
      RiderIneligibleReason._('PAY_ON_DELIVERY_OFF');

  /// No position yet: call `sendRiderLocations`
  static const noLocation = RiderIneligibleReason._('NO_LOCATION');

  /// Their last position is over 24 hours old
  static const locationStale = RiderIneligibleReason._('LOCATION_STALE');

  /// They are the sender or work for them
  static const senderOrTheirOrg =
      RiderIneligibleReason._('SENDER_OR_THEIR_ORG');

  /// They accepted as many jobs as allowed that the customers have not paid yet
  static const tooManyUnpaid = RiderIneligibleReason._('TOO_MANY_UNPAID');

  /// The owner switched this work off for them in Waysdrop
  static const permissionOff = RiderIneligibleReason._('PERMISSION_OFF');

  /// They own a vehicle, so you cannot give them one
  static const ownsVehicle = RiderIneligibleReason._('OWNS_VEHICLE');

  /// Every value this version of the SDK knows.
  static const values = [
    courierBusy,
    profileNotActive,
    accountNotInGoodStanding,
    matchingOff,
    noEligibleVehicle,
    papersExpired,
    missingPackageTypes,
    payOnDeliveryOff,
    noLocation,
    locationStale,
    senderOrTheirOrg,
    tooManyUnpaid,
    permissionOff,
    ownsVehicle
  ];

  /// False for a value from a newer API.
  bool get isKnown => values.contains(this);
}

/// One bad field.
final class FieldError {
  FieldError._(
    this.json, {
    required this.field,
    required this.message,
  });

  /// Reads the JSON of the API. Throws a [FormatException] when a field is missing or of the wrong kind.
  factory FieldError.fromJson(Map<String, dynamic> json) => FieldError._(
        json,
        field: read(json, 'field', asString),
        message: read(json, 'message', asString),
      );

  /// The JSON as Waysdrop sent it, fields of a newer API included.
  final Map<String, dynamic> json;

  /// Which one, with dots for nesting.
  final String field;

  /// What is wrong with it.
  final String message;

  /// The fields this version knows, as JSON.
  Map<String, dynamic> toJson() => {
        'field': field,
        'message': message,
      };
}
