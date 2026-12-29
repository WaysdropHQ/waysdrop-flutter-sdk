// Multi-stop deliveries: up to 10 pickups and 20 drop-offs (21 stops) as one
// delivery for one courier. Request types are sealed so the either/or rules
// hold at compile time (a quote or stops, WALLET or CHECKOUT, SCHEDULED with a
// slot); response enums the server can extend are Strings with constants, so
// an unknown value never fails a parse.

import 'json.dart';
import 'types.dart';

// ---------------------------------------------------------------- money

/// Money as the API sends it: integer minor units in a string, and an
/// ISO 4217 code. Read the amount with `parseMinorUnits`.
class MoneyWire {
  const MoneyWire({required this.amountMinor, required this.currency});

  final String amountMinor;
  final String currency;

  factory MoneyWire.fromJson(Map<String, dynamic> json) => MoneyWire(
        amountMinor: json['amountMinor'] as String,
        currency: json['currency'] as String,
      );

  Map<String, dynamic> toJson() =>
      {'amountMinor': amountMinor, 'currency': currency};
}

/// Money as the API accepts it (`payOnDelivery.amount`): non-negative minor
/// units. Build it with `minorUnits`.
class MoneyInput {
  const MoneyInput({required this.amountMinor, required this.currency});

  final String amountMinor;
  final String currency;

  Map<String, dynamic> toJson() =>
      {'amountMinor': amountMinor, 'currency': currency};
}

// ---------------------------------------------------------------- request types

enum AddressPinSource {
  confirmedPin('CONFIRMED_PIN'),
  gps('GPS'),
  place('PLACE'),
  geocode('GEOCODE');

  const AddressPinSource(this.wire);
  final String wire;
}

/// One stop's address. Every field is optional; unset ones are omitted.
class StopAddressInput {
  const StopAddressInput({
    this.id,
    this.address,
    this.floor,
    this.lat,
    this.lon,
    this.googlePlaceId,
    this.pinSource,
    this.gpsAccuracyM,
    this.gpsFixAt,
    this.landmark,
    this.deliveryInstructions,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
    this.additionalNote,
  });

  /// A saved address of the account (uuid).
  final String? id;

  /// Max 500 characters.
  final String? address;

  /// Max 100 characters.
  final String? floor;

  /// -90..90.
  final double? lat;

  /// -180..180 (`lon`, not `lng`).
  final double? lon;
  final String? googlePlaceId;
  final AddressPinSource? pinSource;

  /// 0..5000.
  final int? gpsAccuracyM;

  /// ISO 8601.
  final String? gpsFixAt;

  /// Max 120 characters.
  final String? landmark;

  /// Max 500 characters.
  final String? deliveryInstructions;

  /// Max 120 characters.
  final String? contactName;

  /// International, `+234...`.
  final String? contactPhone;
  final String? contactEmail;

  /// Max 500 characters.
  final String? additionalNote;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        if (address != null) 'address': address,
        if (floor != null) 'floor': floor,
        if (lat != null) 'lat': lat,
        if (lon != null) 'lon': lon,
        if (googlePlaceId != null) 'googlePlaceId': googlePlaceId,
        if (pinSource != null) 'pinSource': pinSource!.wire,
        if (gpsAccuracyM != null) 'gpsAccuracyM': gpsAccuracyM,
        if (gpsFixAt != null) 'gpsFixAt': gpsFixAt,
        if (landmark != null) 'landmark': landmark,
        if (deliveryInstructions != null)
          'deliveryInstructions': deliveryInstructions,
        if (contactName != null) 'contactName': contactName,
        if (contactPhone != null) 'contactPhone': contactPhone,
        if (contactEmail != null) 'contactEmail': contactEmail,
        if (additionalNote != null) 'additionalNote': additionalNote,
      };
}

class StopContact {
  const StopContact({this.name, this.phone});

  /// Max 120 characters.
  final String? name;
  final String? phone;

  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
      };
}

class RecipientContact {
  const RecipientContact({this.name, this.phone, this.shareTracking});

  /// Max 120 characters.
  final String? name;
  final String? phone;

  /// Default true when null.
  final bool? shareTracking;

  Map<String, dynamic> toJson() => {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (shareTracking != null) 'shareTracking': shareTracking,
      };
}

/// A saved package ([packageId]) under your own [ref]
/// (`^[A-Za-z0-9_-]{1,40}$`, unique in the request).
class PickupPackageInput {
  const PickupPackageInput({required this.ref, required this.packageId});

  final String ref;
  final String packageId;

  Map<String, dynamic> toJson() => {'ref': ref, 'packageId': packageId};
}

/// One pickup (1..10 per request).
class PickupInput {
  const PickupInput({
    required this.ref,
    required this.address,
    required this.packages,
    this.contact,
    this.windowStart,
    this.windowEnd,
  });

  final String ref;
  final StopAddressInput address;

  /// 1..20.
  final List<PickupPackageInput> packages;
  final StopContact? contact;

  /// ISO 8601.
  final String? windowStart;
  final String? windowEnd;

  Map<String, dynamic> toJson() => {
        'ref': ref,
        'address': address.toJson(),
        if (contact != null) 'contact': contact!.toJson(),
        'packages': [for (final p in packages) p.toJson()],
        if (windowStart != null) 'windowStart': windowStart,
        if (windowEnd != null) 'windowEnd': windowEnd,
      };
}

enum RemitTo {
  myWallet('MY_WALLET'),
  courierWallet('COURIER_WALLET');

  const RemitTo(this.wire);
  final String wire;
}

/// Collect the goods price from the recipient before handing over.
class DropoffPayOnDeliveryInput {
  const DropoffPayOnDeliveryInput({required this.amount, this.remitTo});

  /// Goods price only, in the quote currency.
  final MoneyInput amount;

  /// Default `MY_WALLET` when null.
  final RemitTo? remitTo;

  Map<String, dynamic> toJson() => {
        'amount': amount.toJson(),
        if (remitTo != null) 'remitTo': remitTo!.wire,
      };
}

class DeliverySlotInput {
  const DeliverySlotInput({required this.date, required this.window});

  /// `YYYY-MM-DD`.
  final String date;

  /// `'09:00 - 12:00'`.
  final String window;

  Map<String, dynamic> toJson() => {'date': date, 'window': window};
}

/// Timing: `SCHEDULED` always with a slot, the others never. [TimingDefault]
/// sends neither `urgency` nor `slot`.
sealed class DeliveryTiming {
  const DeliveryTiming();

  Map<String, dynamic> toJson();
}

class TimingDefault extends DeliveryTiming {
  const TimingDefault();

  @override
  Map<String, dynamic> toJson() => const {};
}

class TimingPriority extends DeliveryTiming {
  const TimingPriority();

  @override
  Map<String, dynamic> toJson() => const {'urgency': 'PRIORITY'};
}

class TimingStandard extends DeliveryTiming {
  const TimingStandard();

  @override
  Map<String, dynamic> toJson() => const {'urgency': 'STANDARD'};
}

class TimingScheduled extends DeliveryTiming {
  const TimingScheduled(this.slot);

  final DeliverySlotInput slot;

  @override
  Map<String, dynamic> toJson() =>
      {'urgency': 'SCHEDULED', 'slot': slot.toJson()};
}

/// How the courier is chosen. Each mode carries the id it needs.
sealed class CourierChoice {
  const CourierChoice();

  Map<String, dynamic> toJson();
}

class CourierAnyone extends CourierChoice {
  const CourierAnyone();

  @override
  Map<String, dynamic> toJson() => const {'mode': 'ANYONE'};
}

class CourierSaved extends CourierChoice {
  /// [courierProfileIds] (1..10 uuids) is optional; null means all your
  /// saved couriers.
  const CourierSaved({this.courierProfileIds});

  final List<String>? courierProfileIds;

  @override
  Map<String, dynamic> toJson() => {
        'mode': 'SAVED',
        if (courierProfileIds != null) 'courierProfileIds': courierProfileIds,
      };
}

class CourierCompany extends CourierChoice {
  const CourierCompany(this.companyProfileId);

  final String companyProfileId;

  @override
  Map<String, dynamic> toJson() =>
      {'mode': 'COMPANY', 'companyProfileId': companyProfileId};
}

class CourierSpecific extends CourierChoice {
  const CourierSpecific(this.courierProfileId);

  final String courierProfileId;

  @override
  Map<String, dynamic> toJson() =>
      {'mode': 'SPECIFIC', 'courierProfileId': courierProfileId};
}

/// One drop-off (1..20 per request).
class DropoffInput {
  const DropoffInput({
    required this.address,
    required this.packageRefs,
    this.recipient,
    this.payOnDelivery,
    this.windowStart,
    this.windowEnd,
    this.fleetTypeId,
    this.courier,
    this.timing = const TimingDefault(),
  });

  final StopAddressInput address;

  /// 1..20 refs of the request's pickup packages.
  final List<String> packageRefs;
  final RecipientContact? recipient;
  final DropoffPayOnDeliveryInput? payOnDelivery;
  final String? windowStart;
  final String? windowEnd;
  final String? fleetTypeId;
  final CourierChoice? courier;
  final DeliveryTiming timing;

  Map<String, dynamic> toJson() => {
        'address': address.toJson(),
        if (recipient != null) 'recipient': recipient!.toJson(),
        'packageRefs': packageRefs,
        if (payOnDelivery != null) 'payOnDelivery': payOnDelivery!.toJson(),
        if (windowStart != null) 'windowStart': windowStart,
        if (windowEnd != null) 'windowEnd': windowEnd,
        if (fleetTypeId != null) 'fleetTypeId': fleetTypeId,
        if (courier != null) 'courier': courier!.toJson(),
        ...timing.toJson(),
      };
}

enum FeePayer {
  creator('CREATOR'),
  recipient('RECIPIENT'),
  split('SPLIT');

  const FeePayer(this.wire);
  final String wire;

  static FeePayer fromWire(String wire) => values.firstWhere(
        (p) => p.wire == wire,
        orElse: () => throw FormatException('Unknown fee payer: $wire'),
      );
}

/// The body of the quote route, and the stops of a create that is not made
/// from a quote. 1..10 pickups, 1..20 drop-offs, at most 21 stops in all.
class DeliveryStopsRequest {
  const DeliveryStopsRequest({
    required this.pickups,
    required this.dropoffs,
    this.keepOrder,
    this.fleetTypeId,
    this.timeZone,
    this.feePayer,
    this.courier,
    this.timing = const TimingDefault(),
  });

  final List<PickupInput> pickups;
  final List<DropoffInput> dropoffs;
  final bool? keepOrder;
  final String? fleetTypeId;

  /// IANA, e.g. `Africa/Lagos`.
  final String? timeZone;
  final FeePayer? feePayer;
  final CourierChoice? courier;
  final DeliveryTiming timing;

  Map<String, dynamic> toJson() => {
        'pickups': [for (final p in pickups) p.toJson()],
        'dropoffs': [for (final d in dropoffs) d.toJson()],
        if (keepOrder != null) 'keepOrder': keepOrder,
        if (fleetTypeId != null) 'fleetTypeId': fleetTypeId,
        if (timeZone != null) 'timeZone': timeZone,
        if (feePayer != null) 'feePayer': feePayer!.wire,
        if (courier != null) 'courier': courier!.toJson(),
        ...timing.toJson(),
      };
}

/// What a create books: EITHER a quote OR the stops. Beside a quote none of
/// the stop options can be sent.
sealed class CreateSource {
  const CreateSource();

  Map<String, dynamic> toJson();
}

class CreateFromQuote extends CreateSource {
  const CreateFromQuote(this.quoteId);

  final String quoteId;

  @override
  Map<String, dynamic> toJson() => {'quoteId': quoteId};
}

class CreateFromStops extends CreateSource {
  const CreateFromStops(this.stops);

  final DeliveryStopsRequest stops;

  @override
  Map<String, dynamic> toJson() => stops.toJson();
}

/// How a create is paid: [WalletPayment] may carry a wallet currency and
/// never a callback URL; [CheckoutPayment] never a wallet currency and may
/// carry a callback URL.
sealed class MultiStopPaymentInput {
  const MultiStopPaymentInput();

  Map<String, dynamic> toJson();
}

class WalletPayment extends MultiStopPaymentInput {
  /// [walletCurrency] is `^[A-Z]{3}$`.
  const WalletPayment({this.walletCurrency});

  final String? walletCurrency;

  @override
  Map<String, dynamic> toJson() => {
        'payment': {
          'method': 'WALLET',
          if (walletCurrency != null) 'walletCurrency': walletCurrency,
        },
      };
}

class CheckoutPayment extends MultiStopPaymentInput {
  /// [callbackUrl]: Leave it out. Only pages of Waysdrop itself are accepted
  /// (400 otherwise).
  const CheckoutPayment({this.callbackUrl});

  final String? callbackUrl;

  @override
  Map<String, dynamic> toJson() => {
        'payment': {'method': 'CHECKOUT'},
        if (callbackUrl != null) 'callbackUrl': callbackUrl,
      };
}

/// The body of the create route: a [source], the [payment] and the options.
class CreateMultiStopDelivery {
  const CreateMultiStopDelivery({
    required this.source,
    required this.payment,
    this.externalReference,
    this.note,
    this.requireCollectionProofCode,
    this.requireDeliveryProofCode,
    this.notifyRecipients,
  });

  final CreateSource source;
  final MultiStopPaymentInput payment;

  /// Max 128 characters, unique per account.
  final String? externalReference;

  /// Max 128 characters.
  final String? note;

  /// Default true when null.
  final bool? requireCollectionProofCode;

  /// Default true when null; ignored when any drop-off has `payOnDelivery`.
  final bool? requireDeliveryProofCode;

  /// Default true when null.
  final bool? notifyRecipients;

  Map<String, dynamic> toJson() => {
        ...source.toJson(),
        ...payment.toJson(),
        if (externalReference != null) 'externalReference': externalReference,
        if (note != null) 'note': note,
        if (requireCollectionProofCode != null)
          'requireCollectionProofCode': requireCollectionProofCode,
        if (requireDeliveryProofCode != null)
          'requireDeliveryProofCode': requireDeliveryProofCode,
        if (notifyRecipients != null) 'notifyRecipients': notifyRecipients,
      };
}

// ---------------------------------------------------------------- quote response

/// A quoted stop's address. The quote uses `lng`; delivery reads use `lon`.
class QuoteStopAddress {
  const QuoteStopAddress({
    required this.addressLine1,
    required this.lat,
    required this.lng,
    this.floor,
    this.landmark,
  });

  final String addressLine1;
  final String? floor;
  final double lat;
  final double lng;
  final String? landmark;

  factory QuoteStopAddress.fromJson(Map<String, dynamic> json) =>
      QuoteStopAddress(
        addressLine1: json['addressLine1'] as String,
        floor: json['floor'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        landmark: json['landmark'] as String?,
      );
}

/// One stop of the plan, for every kind: [pickupRefs] is set on DROPOFF and
/// RETURN stops and [feeShare] on DROPOFF stops. An unknown [kind] keeps the
/// base fields.
class QuoteStop {
  const QuoteStop({
    required this.ref,
    required this.position,
    required this.kind,
    required this.status,
    required this.address,
    required this.serviceS,
    required this.packageIds,
    this.inputRef,
    this.windowStart,
    this.windowEnd,
    this.pickupRefs,
    this.feeShare,
  });

  /// `p0`, `p1`... (`pickups[i]`) or `d0`, `d1`... (`dropoffs[i]`).
  final String ref;

  /// The visiting order.
  final int position;

  /// See [DeliveryStopKind].
  final String kind;
  final String status;
  final String? inputRef;
  final QuoteStopAddress address;
  final String? windowStart;
  final String? windowEnd;
  final int serviceS;
  final List<String> packageIds;
  final List<String>? pickupRefs;
  final MoneyWire? feeShare;

  factory QuoteStop.fromJson(Map<String, dynamic> json) => QuoteStop(
        ref: json['ref'] as String,
        position: json['position'] as int,
        kind: json['kind'] as String,
        status: json['status'] as String,
        inputRef: json['inputRef'] as String?,
        address:
            QuoteStopAddress.fromJson(json['address'] as Map<String, dynamic>),
        windowStart: json['windowStart'] as String?,
        windowEnd: json['windowEnd'] as String?,
        serviceS: json['serviceS'] as int,
        packageIds: _strings(json['packageIds'])!,
        pickupRefs: _strings(json['pickupRefs']),
        feeShare: json['feeShare'] == null
            ? null
            : MoneyWire.fromJson(json['feeShare'] as Map<String, dynamic>),
      );
}

class QuoteLeg {
  const QuoteLeg({
    required this.seq,
    required this.fromRef,
    required this.toRef,
    required this.distanceM,
    required this.durationS,
    required this.source,
  });

  final int seq;
  final String fromRef;
  final String toRef;
  final int distanceM;
  final int durationS;
  final String source;

  factory QuoteLeg.fromJson(Map<String, dynamic> json) => QuoteLeg(
        seq: json['seq'] as int,
        fromRef: json['fromRef'] as String,
        toRef: json['toRef'] as String,
        distanceM: json['distanceM'] as int,
        durationS: json['durationS'] as int,
        source: json['source'] as String,
      );
}

class QuotePlan {
  const QuotePlan({
    required this.version,
    required this.algorithm,
    required this.stops,
    required this.legs,
    required this.totalDistanceM,
    required this.etaS,
    required this.degraded,
    this.optimizedSavingsM,
  });

  final int version;
  final String algorithm;
  final List<QuoteStop> stops;
  final List<QuoteLeg> legs;
  final int totalDistanceM;
  final int etaS;
  final bool degraded;
  final int? optimizedSavingsM;

  factory QuotePlan.fromJson(Map<String, dynamic> json) => QuotePlan(
        version: json['version'] as int,
        algorithm: json['algorithm'] as String,
        stops: castList(json['stops'], QuoteStop.fromJson),
        legs: castList(json['legs'], QuoteLeg.fromJson),
        totalDistanceM: json['totalDistanceM'] as int,
        etaS: json['etaS'] as int,
        degraded: json['degraded'] as bool,
        optimizedSavingsM: json['optimizedSavingsM'] as int?,
      );
}

class PriceLine {
  const PriceLine(
      {required this.code, required this.label, required this.amount});

  /// See [PriceLineCode].
  final String code;
  final String label;
  final MoneyWire amount;

  factory PriceLine.fromJson(Map<String, dynamic> json) => PriceLine(
        code: json['code'] as String,
        label: json['label'] as String,
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
      );
}

class QuoteSlot {
  const QuoteSlot({required this.date, required this.window, this.timeZone});

  final String date;
  final String window;
  final String? timeZone;

  factory QuoteSlot.fromJson(Map<String, dynamic> json) => QuoteSlot(
        date: json['date'] as String,
        window: json['window'] as String,
        timeZone: json['timeZone'] as String?,
      );
}

/// One drop-off's share of the total.
class StopShare {
  const StopShare({required this.ref, required this.amount});

  final String ref;
  final MoneyWire amount;

  factory StopShare.fromJson(Map<String, dynamic> json) => StopShare(
        ref: json['ref'] as String,
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
      );
}

class QuoteCourier {
  const QuoteCourier({required this.matching, required this.courierProfileIds});

  /// See [CourierMatching].
  final String matching;
  final List<String> courierProfileIds;

  factory QuoteCourier.fromJson(Map<String, dynamic> json) => QuoteCourier(
        matching: json['matching'] as String,
        courierProfileIds: _strings(json['courierProfileIds'])!,
      );
}

class QuoteFeePayer {
  const QuoteFeePayer({
    required this.payer,
    required this.creatorDue,
    required this.recipientDue,
  });

  final FeePayer payer;
  final MoneyWire creatorDue;
  final MoneyWire recipientDue;

  factory QuoteFeePayer.fromJson(Map<String, dynamic> json) => QuoteFeePayer(
        payer: FeePayer.fromWire(json['payer'] as String),
        creatorDue:
            MoneyWire.fromJson(json['creatorDue'] as Map<String, dynamic>),
        recipientDue:
            MoneyWire.fromJson(json['recipientDue'] as Map<String, dynamic>),
      );
}

enum UrgencyType {
  priority('PRIORITY'),
  standard('STANDARD'),
  scheduled('SCHEDULED');

  const UrgencyType(this.wire);
  final String wire;

  static UrgencyType fromWire(String wire) => values.firstWhere(
        (u) => u.wire == wire,
        orElse: () => throw FormatException('Unknown urgency: $wire'),
      );
}

/// The response of `quoteMultiStopDelivery`. Money is in integer minor units.
class MultiStopQuote {
  const MultiStopQuote({
    required this.quoteId,
    required this.expiresAt,
    required this.currency,
    required this.routeType,
    required this.plan,
    required this.priceLines,
    required this.total,
    required this.perStopShare,
    required this.courier,
    required this.feePayer,
    this.fleetTypeId,
    this.urgency,
    this.slot,
  });

  final String quoteId;
  final String expiresAt;
  final String currency;

  /// See [RouteType].
  final String routeType;
  final String? fleetTypeId;

  /// Null means STANDARD.
  final UrgencyType? urgency;
  final QuoteSlot? slot;
  final QuotePlan plan;
  final List<PriceLine> priceLines;
  final MoneyWire total;

  /// Sums to [total].
  final List<StopShare> perStopShare;
  final QuoteCourier courier;
  final QuoteFeePayer feePayer;

  factory MultiStopQuote.fromJson(Map<String, dynamic> json) => MultiStopQuote(
        quoteId: json['quoteId'] as String,
        expiresAt: json['expiresAt'] as String,
        currency: json['currency'] as String,
        routeType: json['routeType'] as String,
        fleetTypeId: json['fleetTypeId'] as String?,
        urgency: json['urgency'] == null
            ? null
            : UrgencyType.fromWire(json['urgency'] as String),
        slot: json['slot'] == null
            ? null
            : QuoteSlot.fromJson(json['slot'] as Map<String, dynamic>),
        plan: QuotePlan.fromJson(json['plan'] as Map<String, dynamic>),
        priceLines: castList(json['priceLines'], PriceLine.fromJson),
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        perStopShare: castList(json['perStopShare'], StopShare.fromJson),
        courier: QuoteCourier.fromJson(json['courier'] as Map<String, dynamic>),
        feePayer:
            QuoteFeePayer.fromJson(json['feePayer'] as Map<String, dynamic>),
      );
}

// ---------------------------------------------------------------- delivery reads and the create result

enum DeliveryEngine {
  v2('V2'),
  legacy('LEGACY');

  const DeliveryEngine(this.wire);
  final String wire;

  static DeliveryEngine fromWire(String wire) => values.firstWhere(
        (e) => e.wire == wire,
        orElse: () => throw FormatException('Unknown delivery engine: $wire'),
      );
}

/// How many of a delivered delivery's drop-offs were completed.
enum DropOutcome {
  all('ALL'),
  some('SOME'),
  none('NONE');

  const DropOutcome(this.wire);
  final String wire;

  static DropOutcome fromWire(String wire) => values.firstWhere(
        (o) => o.wire == wire,
        orElse: () => throw FormatException('Unknown drop outcome: $wire'),
      );
}

/// A stop's address on a delivery read. Every key is optional
/// (`getDelivery` drops `city`; webhooks include it).
class DeliveryStopAddress {
  const DeliveryStopAddress({
    this.id,
    this.label,
    this.addressLine1,
    this.addressLine2,
    this.floor,
    this.city,
    this.state,
    this.region,
    this.country,
    this.countryCode,
    this.zipCode,
    this.lat,
    this.lon,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
    this.note,
  });

  final String? id;
  final String? label;
  final String? addressLine1;
  final String? addressLine2;
  final String? floor;
  final String? city;
  final String? state;
  final String? region;
  final String? country;
  final String? countryCode;
  final String? zipCode;
  final double? lat;
  final double? lon;
  final String? contactName;
  final String? contactPhone;
  final String? contactEmail;
  final String? note;

  factory DeliveryStopAddress.fromJson(Map<String, dynamic> json) =>
      DeliveryStopAddress(
        id: json['id'] as String?,
        label: json['label'] as String?,
        addressLine1: json['addressLine1'] as String?,
        addressLine2: json['addressLine2'] as String?,
        floor: json['floor'] as String?,
        city: json['city'] as String?,
        state: json['state'] as String?,
        region: json['region'] as String?,
        country: json['country'] as String?,
        countryCode: json['countryCode'] as String?,
        zipCode: json['zipCode'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lon: (json['lon'] as num?)?.toDouble(),
        contactName: json['contactName'] as String?,
        contactPhone: json['contactPhone'] as String?,
        contactEmail: json['contactEmail'] as String?,
        note: json['note'] as String?,
      );
}

/// One stop of a V2 delivery (also `data.object` of `delivery.stop.*` v2
/// webhooks).
class DeliveryStop {
  const DeliveryStop({
    required this.object,
    required this.id,
    required this.deliveryId,
    required this.sequence,
    required this.kind,
    required this.status,
    this.trackingId,
    this.address,
    this.arrivedAt,
    this.completedAt,
    this.failedReason,
  });

  final String object;
  final String id;
  final String deliveryId;
  final String? trackingId;

  /// The stop number, NOT the visiting order (the list order is).
  final int sequence;

  /// See [DeliveryStopKind].
  final String kind;

  /// See [DeliveryStopStatus].
  final String status;
  final DeliveryStopAddress? address;
  final String? arrivedAt;
  final String? completedAt;

  /// See [DeliveryStopFailedReason].
  final String? failedReason;

  factory DeliveryStop.fromJson(Map<String, dynamic> json) => DeliveryStop(
        object: json['object'] as String,
        id: json['id'] as String,
        deliveryId: json['deliveryId'] as String,
        trackingId: json['trackingId'] as String?,
        sequence: json['sequence'] as int,
        kind: json['kind'] as String,
        status: json['status'] as String,
        address: json['address'] == null
            ? null
            : DeliveryStopAddress.fromJson(
                json['address'] as Map<String, dynamic>),
        arrivedAt: json['arrivedAt'] as String?,
        completedAt: json['completedAt'] as String?,
        failedReason: json['failedReason'] as String?,
      );
}

class ListP2pDelivery {
  const ListP2pDelivery({
    required this.id,
    required this.totalValue,
    required this.totalValueDisplay,
  });

  final String id;
  final String totalValue;
  final DisplayMoney totalValueDisplay;

  factory ListP2pDelivery.fromJson(Map<String, dynamic> json) =>
      ListP2pDelivery(
        id: json['id'] as String,
        totalValue: json['totalValue'] as String,
        totalValueDisplay: DisplayMoney.fromJson(
            json['totalValueDisplay'] as Map<String, dynamic>),
      );
}

/// A row of `listDeliveries`.
class DeliveryListItem {
  const DeliveryListItem({
    required this.id,
    required this.status,
    required this.type,
    required this.createdAt,
    required this.deliveryFee,
    required this.deliveryFeeDisplay,
    required this.engine,
    required this.stopCount,
    this.trackingId,
    this.p2pDelivery,
  });

  final String id;
  final String? trackingId;

  /// See [DeliveryStatus].
  final String status;

  /// See [DeliveryType].
  final String type;
  final String createdAt;
  final String deliveryFee;
  final DisplayMoney deliveryFeeDisplay;
  final ListP2pDelivery? p2pDelivery;
  final DeliveryEngine engine;
  final int stopCount;

  factory DeliveryListItem.fromJson(Map<String, dynamic> json) =>
      DeliveryListItem(
        id: json['id'] as String,
        trackingId: json['trackingId'] as String?,
        status: json['status'] as String,
        type: json['type'] as String,
        createdAt: json['createdAt'] as String,
        deliveryFee: json['deliveryFee'] as String,
        deliveryFeeDisplay: DisplayMoney.fromJson(
            json['deliveryFeeDisplay'] as Map<String, dynamic>),
        p2pDelivery: json['p2pDelivery'] == null
            ? null
            : ListP2pDelivery.fromJson(
                json['p2pDelivery'] as Map<String, dynamic>),
        engine: DeliveryEngine.fromWire(json['engine'] as String),
        stopCount: json['stopCount'] as int,
      );
}

class WalletDebitFx {
  const WalletDebitFx({this.rateUsdToLocal, this.source, this.capturedAt});

  final String? rateUsdToLocal;

  @Deprecated('Waysdrop\'s own name for where the rate came from. It is still '
      'sent; don\'t use it.')
  final String? source;
  final String? capturedAt;

  factory WalletDebitFx.fromJson(Map<String, dynamic> json) => WalletDebitFx(
        rateUsdToLocal: json['rateUsdToLocal'] as String?,
        source: json['source'] as String?,
        capturedAt: json['capturedAt'] as String?,
      );
}

class WalletDebit {
  const WalletDebit(
      {required this.amount, required this.covers, required this.fx});

  final MoneyWire amount;
  final MoneyWire covers;
  final WalletDebitFx fx;

  factory WalletDebit.fromJson(Map<String, dynamic> json) => WalletDebit(
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
        covers: MoneyWire.fromJson(json['covers'] as Map<String, dynamic>),
        fx: WalletDebitFx.fromJson(json['fx'] as Map<String, dynamic>),
      );
}

/// The hosted checkout of a pending payment. Every key is optional; the keys
/// are snake_case as the API sends them.
class HostedCheckoutSession {
  const HostedCheckoutSession({
    this.reference,
    this.checkoutUrl,
    this.authorizationUrl,
    this.accessCode,
    this.processor,
    this.chargeCurrency,
    this.chargeAmount,
    this.amountUsd,
  });

  final String? reference;
  final String? checkoutUrl;
  final String? authorizationUrl;
  final String? accessCode;

  /// `PAYSTACK`, `NOMBA`, `STRIPE`, or a processor added later.
  final String? processor;
  final String? chargeCurrency;

  /// Display only.
  final double? chargeAmount;
  final double? amountUsd;

  factory HostedCheckoutSession.fromJson(Map<String, dynamic> json) =>
      HostedCheckoutSession(
        reference: json['reference'] as String?,
        checkoutUrl: json['checkout_url'] as String?,
        authorizationUrl: json['authorization_url'] as String?,
        accessCode: json['access_code'] as String?,
        processor: json['processor'] as String?,
        chargeCurrency: json['charge_currency'] as String?,
        chargeAmount: (json['charge_amount'] as num?)?.toDouble(),
        amountUsd: (json['amount_usd'] as num?)?.toDouble(),
      );
}

class PackageValuePayment {
  const PackageValuePayment({required this.amount, required this.debits});

  final MoneyWire amount;
  final List<WalletDebit> debits;

  factory PackageValuePayment.fromJson(Map<String, dynamic> json) =>
      PackageValuePayment(
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
        debits: castList(json['debits'], WalletDebit.fromJson),
      );
}

/// The creator's payment, by `status`: [MultiStopPaymentPaid] or
/// [MultiStopPaymentPending]. Every field but the status is optional: a
/// replay after 24 h returns only the status (and debits).
sealed class MultiStopPayment {
  const MultiStopPayment({this.reference, this.payer, this.due});

  final String? reference;
  final String? payer;
  final MoneyWire? due;

  factory MultiStopPayment.fromJson(Map<String, dynamic> json) {
    switch (json['status']) {
      case 'PAID':
        return MultiStopPaymentPaid.fromJson(json);
      case 'PENDING':
        return MultiStopPaymentPending.fromJson(json);
      default:
        throw FormatException('Unknown payment status: ${json['status']}');
    }
  }
}

PackageValuePayment? _packageValue(Object? raw) => raw == null
    ? null
    : PackageValuePayment.fromJson(raw as Map<String, dynamic>);

MoneyWire? _money(Object? raw) =>
    raw == null ? null : MoneyWire.fromJson(raw as Map<String, dynamic>);

class MultiStopPaymentPaid extends MultiStopPayment {
  const MultiStopPaymentPaid({
    super.reference,
    super.payer,
    super.due,
    this.packageValue,
    this.debits,
    this.walletChannel,
  });

  final PackageValuePayment? packageValue;
  final List<WalletDebit>? debits;

  /// See [WalletChannel].
  final String? walletChannel;

  factory MultiStopPaymentPaid.fromJson(Map<String, dynamic> json) =>
      MultiStopPaymentPaid(
        reference: json['reference'] as String?,
        payer: json['payer'] as String?,
        due: _money(json['due']),
        packageValue: _packageValue(json['packageValue']),
        debits: json['debits'] == null
            ? null
            : castList(json['debits'], WalletDebit.fromJson),
        walletChannel: json['walletChannel'] as String?,
      );
}

class MultiStopPaymentPending extends MultiStopPayment {
  const MultiStopPaymentPending({
    super.reference,
    super.payer,
    super.due,
    this.packageValue,
    this.checkoutUrl,
    this.hostedCheckout,
  });

  final PackageValuePayment? packageValue;
  final String? checkoutUrl;
  final HostedCheckoutSession? hostedCheckout;

  factory MultiStopPaymentPending.fromJson(Map<String, dynamic> json) =>
      MultiStopPaymentPending(
        reference: json['reference'] as String?,
        payer: json['payer'] as String?,
        due: _money(json['due']),
        packageValue: _packageValue(json['packageValue']),
        checkoutUrl: json['checkoutUrl'] as String?,
        hostedCheckout: json['hostedCheckout'] == null
            ? null
            : HostedCheckoutSession.fromJson(
                json['hostedCheckout'] as Map<String, dynamic>),
      );
}

enum RecipientPaymentStatus {
  pending('PENDING'),
  paid('PAID'),
  expired('EXPIRED'),
  failed('FAILED');

  const RecipientPaymentStatus(this.wire);
  final String wire;

  static RecipientPaymentStatus fromWire(String wire) => values.firstWhere(
        (s) => s.wire == wire,
        orElse: () =>
            throw FormatException('Unknown recipient payment status: $wire'),
      );
}

/// The recipient's part of the fee (`feePayer` RECIPIENT or SPLIT).
class RecipientPayment {
  const RecipientPayment(
      {required this.status, required this.amount, this.checkoutUrl});

  final RecipientPaymentStatus status;
  final MoneyWire amount;
  final String? checkoutUrl;

  factory RecipientPayment.fromJson(Map<String, dynamic> json) =>
      RecipientPayment(
        status: RecipientPaymentStatus.fromWire(json['status'] as String),
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
        checkoutUrl: json['checkoutUrl'] as String?,
      );
}

/// The response of `createMultiStopDelivery`. [payment] and [recipient] are
/// null when `externalReference` matched a delivery you already made: nothing
/// was charged.
class MultiStopDeliveryResult {
  const MultiStopDeliveryResult({
    required this.engine,
    required this.delivery,
    this.payment,
    this.recipient,
  });

  final DeliveryEngine engine;
  final DeliveryDetail delivery;
  final MultiStopPayment? payment;
  final RecipientPayment? recipient;

  factory MultiStopDeliveryResult.fromJson(Map<String, dynamic> json) =>
      MultiStopDeliveryResult(
        engine: DeliveryEngine.fromWire(json['engine'] as String),
        delivery:
            DeliveryDetail.fromJson(json['delivery'] as Map<String, dynamic>),
        payment: json['payment'] == null
            ? null
            : MultiStopPayment.fromJson(
                json['payment'] as Map<String, dynamic>),
        recipient: json['recipient'] == null
            ? null
            : RecipientPayment.fromJson(
                json['recipient'] as Map<String, dynamic>),
      );
}

List<String>? _strings(Object? raw) =>
    raw == null ? null : List<String>.from(raw as List<dynamic>);

// ---------------------------------------------------------------- open enums (strings the server can extend)

/// `DeliveryStop.kind` and `QuoteStop.kind`.
abstract final class DeliveryStopKind {
  static const pickup = 'PICKUP';
  static const dropoff = 'DROPOFF';
  static const returnStop = 'RETURN';
  static const handover = 'HANDOVER';
}

/// `DeliveryStop.status`.
abstract final class DeliveryStopStatus {
  static const pending = 'PENDING';
  static const enRoute = 'EN_ROUTE';
  static const arrived = 'ARRIVED';
  static const completed = 'COMPLETED';
  static const failed = 'FAILED';
  static const skipped = 'SKIPPED';
  static const cancelled = 'CANCELLED';
}

/// `DeliveryStop.failedReason`.
abstract final class DeliveryStopFailedReason {
  static const recipientUnreachable = 'RECIPIENT_UNREACHABLE';
  static const addressNotFound = 'ADDRESS_NOT_FOUND';
  static const recipientRefused = 'RECIPIENT_REFUSED';
  static const accessDenied = 'ACCESS_DENIED';
  static const unsafe = 'UNSAFE';
  static const other = 'OTHER';
}

/// `PriceLine.code`.
abstract final class PriceLineCode {
  static const distance = 'DISTANCE';
  static const extraStops = 'EXTRA_STOPS';
  static const weight = 'WEIGHT';
  static const surcharge = 'SURCHARGE';
  static const promo = 'PROMO';
  static const packageHandling = 'PACKAGE_HANDLING';
  static const priority = 'PRIORITY';
}

/// `QuoteCourier.matching`.
abstract final class CourierMatching {
  static const anyone = 'ANYONE';
  static const specific = 'SPECIFIC';
  static const merchantSpecialCouriers = 'MERCHANT_SPECIAL_COURIERS';
}

/// `MultiStopPaymentPaid.walletChannel`.
abstract final class WalletChannel {
  static const merchant = 'MERCHANT';
  static const primary = 'PRIMARY';
}

/// The server's `routeType` values (`MultiStopQuote.routeType`,
/// `DeliverySummary.routeType`).
abstract final class RouteType {
  static const interCity = 'INTER_CITY';
  static const interState = 'INTER_STATE';
  static const interRegion = 'INTER_REGION';
  static const interCountry = 'INTER_COUNTRY';
  static const interContinent = 'INTER_CONTINENT';
}

/// The server's delivery `type` values (`DeliverySummary.type`).
abstract final class DeliveryType {
  static const p2p = 'P2P';
  static const order = 'ORDER';
  static const errand = 'ERRAND';
}

/// The server's delivery `status` values (`DeliverySummary.status`).
abstract final class DeliveryStatus {
  static const requestCreated = 'REQUEST_CREATED';
  static const assigning = 'ASSIGNING';
  static const reassigning = 'REASSIGNING';
  static const packageAssigned = 'PACKAGE_ASSIGNED';
  static const awaitingCollection = 'AWAITING_COLLECTION';
  static const packageCollected = 'PACKAGE_COLLECTED';
  static const inTransit = 'IN_TRANSIT';
  static const delivered = 'DELIVERED';
  static const cancelled = 'CANCELLED';
  static const orderAssigned = 'ORDER_ASSIGNED';
  static const orderConfirmed = 'ORDER_CONFIRMED';
  static const orderCollected = 'ORDER_COLLECTED';
  static const awaitingConfirmation = 'AWAITING_CONFIRMATION';
}
