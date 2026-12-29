import 'json.dart';
import 'multi_stop.dart';

class DisplayMoneyLocal {
  DisplayMoneyLocal({
    required this.currency,
    required this.amount,
    this.symbol,
    this.isStale,
    this.fromSnapshot,
  });

  final String currency;
  final double amount;
  final String? symbol;
  final bool? isStale;
  final bool? fromSnapshot;

  factory DisplayMoneyLocal.fromJson(Map<String, dynamic> json) =>
      DisplayMoneyLocal(
        currency: json['currency'] as String,
        amount: (json['amount'] as num).toDouble(),
        symbol: json['symbol'] as String?,
        isStale: json['isStale'] as bool?,
        fromSnapshot: json['fromSnapshot'] as bool?,
      );
}

class DisplayMoney {
  DisplayMoney({required this.usd, this.local});

  final double usd;
  final DisplayMoneyLocal? local;

  factory DisplayMoney.fromJson(Map<String, dynamic> json) => DisplayMoney(
        usd: (json['usd'] as num).toDouble(),
        local: json['local'] == null
            ? null
            : DisplayMoneyLocal.fromJson(json['local'] as Map<String, dynamic>),
      );
}

class DistanceInfo {
  DistanceInfo({required this.distanceKm, required this.etaSeconds});

  final double distanceKm;
  final double etaSeconds;

  factory DistanceInfo.fromJson(Map<String, dynamic> json) => DistanceInfo(
        distanceKm: (json['distanceKm'] as num).toDouble(),
        etaSeconds: (json['etaSeconds'] as num).toDouble(),
      );
}

class GeoLocation {
  GeoLocation({
    this.id,
    this.addressLine1,
    this.lgaOrCity,
    this.state,
    this.country,
    this.countryCode,
    this.lat,
    this.lon,
    this.googlePlaceId,
  });

  final String? id;
  final String? addressLine1;
  final String? lgaOrCity;
  final String? state;
  final String? country;
  final String? countryCode;
  final double? lat;
  final double? lon;
  final String? googlePlaceId;

  factory GeoLocation.fromJson(Map<String, dynamic> json) => GeoLocation(
        id: json['id'] as String?,
        addressLine1: json['addressLine1'] as String?,
        lgaOrCity: json['lgaOrCity'] as String?,
        state: json['state'] as String?,
        country: json['country'] as String?,
        countryCode: json['countryCode'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lon: (json['lon'] as num?)?.toDouble(),
        googlePlaceId: json['googlePlaceId'] as String?,
      );
}

class CountryLocation {
  CountryLocation({
    required this.value,
    required this.name,
    required this.type,
    required this.country,
    required this.countryCode,
  });

  final String value;
  final String name;
  final String type;
  final String country;
  final String countryCode;

  factory CountryLocation.fromJson(Map<String, dynamic> json) =>
      CountryLocation(
        value: json['value'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        country: json['country'] as String,
        countryCode: json['countryCode'] as String,
      );
}

class StateLocation {
  StateLocation({
    required this.value,
    required this.name,
    required this.type,
    required this.state,
    required this.country,
    required this.countryCode,
  });

  final String value;
  final String name;
  final String type;
  final String state;
  final String country;
  final String countryCode;

  factory StateLocation.fromJson(Map<String, dynamic> json) => StateLocation(
        value: json['value'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        state: json['state'] as String,
        country: json['country'] as String,
        countryCode: json['countryCode'] as String,
      );
}

class CityLocation {
  CityLocation({
    required this.value,
    required this.country,
    required this.countryCode,
    this.locationId,
    this.lat,
    this.lon,
    this.lgaOrCity,
    this.state,
  });

  final String? locationId;
  final String value;
  final String country;
  final String countryCode;
  final double? lat;
  final double? lon;
  final String? lgaOrCity;
  final String? state;

  factory CityLocation.fromJson(Map<String, dynamic> json) => CityLocation(
        locationId: json['locationId'] as String?,
        value: json['value'] as String,
        country: json['country'] as String,
        countryCode: json['countryCode'] as String,
        lat: (json['lat'] as num?)?.toDouble(),
        lon: (json['lon'] as num?)?.toDouble(),
        lgaOrCity: json['lgaOrCity'] as String?,
        state: json['state'] as String?,
      );
}

class FleetType {
  FleetType(
      {required this.id, required this.name, this.icon, this.description});

  final String id;
  final String name;
  final String? icon;
  final String? description;

  factory FleetType.fromJson(Map<String, dynamic> json) => FleetType(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: json['icon'] as String?,
        description: json['description'] as String?,
      );
}

class RouteDataResponse {
  RouteDataResponse({
    required this.distance,
    required this.routeType,
    required this.origin,
    required this.destination,
  });

  final DistanceInfo distance;
  final String routeType;
  final GeoLocation origin;
  final GeoLocation destination;

  factory RouteDataResponse.fromJson(Map<String, dynamic> json) =>
      RouteDataResponse(
        distance:
            DistanceInfo.fromJson(json['distance'] as Map<String, dynamic>),
        routeType: json['routeType'] as String,
        origin: GeoLocation.fromJson(json['origin'] as Map<String, dynamic>),
        destination:
            GeoLocation.fromJson(json['destination'] as Map<String, dynamic>),
      );
}

class PricingResponse {
  PricingResponse(
      {required this.distance, required this.routeType, required this.costs});

  final DistanceInfo distance;
  final String routeType;
  final Map<String, dynamic> costs;

  factory PricingResponse.fromJson(Map<String, dynamic> json) =>
      PricingResponse(
        distance:
            DistanceInfo.fromJson(json['distance'] as Map<String, dynamic>),
        routeType: json['routeType'] as String,
        costs: Map<String, dynamic>.from(json['costs'] as Map),
      );
}

class DeliveryPackage {
  DeliveryPackage({
    required this.id,
    required this.name,
    required this.quantity,
    required this.weight,
    required this.value,
    this.weightDetail,
    this.valueDisplay,
  });

  final String id;
  final String name;
  final int quantity;
  final Object weight;
  final Object value;

  /// The weight as entered; null on servers older than API 3.0.0.
  final PackageWeightDetail? weightDetail;
  final DisplayMoney? valueDisplay;

  factory DeliveryPackage.fromJson(Map<String, dynamic> json) =>
      DeliveryPackage(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: json['quantity'] as int,
        weight: json['weight'] as Object,
        value: json['value'] as Object,
        weightDetail: json['weightDetail'] == null
            ? null
            : PackageWeightDetail.fromJson(
                json['weightDetail'] as Map<String, dynamic>),
        valueDisplay: json['valueDisplay'] == null
            ? null
            : DisplayMoney.fromJson(
                json['valueDisplay'] as Map<String, dynamic>),
      );
}

/// Package weight unit: 1 t = 1000 kg; 1 l counts as 0.98 kg.
enum PackageWeightUnit {
  kg('kg'),
  g('g'),
  lb('lb'),
  t('t'),
  l('l');

  const PackageWeightUnit(this.wire);
  final String wire;

  static PackageWeightUnit fromWire(String wire) =>
      values.firstWhere((u) => u.wire == wire,
          orElse: () => throw FormatException('Unknown weight unit: $wire'));
}

/// The `weight` of a package create/edit body (required on create): one
/// unit's weight, [value] a decimal string above 0 with at most 5 decimal
/// places. Package `size` was removed in API 3.0.0 (a body carrying it is
/// 400 PACKAGE_SIZE_REMOVED).
class PackageWeightInput {
  const PackageWeightInput({required this.value, required this.unit});

  final String value;
  final PackageWeightUnit unit;

  Map<String, dynamic> toJson() => {'value': value, 'unit': unit.wire};
}

/// The weight as entered; kg (an estimate) when no unit was stored.
class PackageWeightDetail {
  const PackageWeightDetail(
      {required this.kg,
      required this.displayValue,
      required this.displayUnit});

  /// Stored kg, a decimal string.
  final String kg;
  final String displayValue;
  final PackageWeightUnit displayUnit;

  factory PackageWeightDetail.fromJson(Map<String, dynamic> json) {
    final display = json['display'] as Map<String, dynamic>;
    return PackageWeightDetail(
      kg: json['kg'] as String,
      displayValue: display['value'] as String,
      displayUnit: PackageWeightUnit.fromWire(display['unit'] as String),
    );
  }
}

class DeliverySummary {
  DeliverySummary({
    required this.id,
    required this.trackingId,
    required this.status,
    this.type,
    this.routeType,
    this.deliveryFee,
    this.origin,
    this.destination,
  });

  final String id;
  final String trackingId;
  final String status;
  final String? type;
  final String? routeType;
  final Object? deliveryFee;
  final GeoLocation? origin;
  final GeoLocation? destination;

  factory DeliverySummary.fromJson(Map<String, dynamic> json) =>
      DeliverySummary(
        id: json['id'] as String,
        trackingId: json['trackingId'] as String,
        status: json['status'] as String,
        type: json['type'] as String?,
        routeType: json['routeType'] as String?,
        deliveryFee: json['deliveryFee'],
        origin: json['origin'] == null
            ? null
            : GeoLocation.fromJson(json['origin'] as Map<String, dynamic>),
        destination: json['destination'] == null
            ? null
            : GeoLocation.fromJson(json['destination'] as Map<String, dynamic>),
      );
}

class DeliveryDetail {
  DeliveryDetail({
    required this.summary,
    this.deliverySteps = const [],
    this.proofs = const [],
    this.fleetType,
    this.p2pDelivery,
    this.courier,
    this.engine,
    this.stops,
    this.planVersion,
    this.outcome,
  });

  final DeliverySummary summary;
  final List<Map<String, dynamic>> deliverySteps;
  final List<Map<String, dynamic>> proofs;
  final FleetType? fleetType;
  final Map<String, dynamic>? p2pDelivery;
  final Map<String, dynamic>? courier;

  /// V2 or LEGACY (see [isV2]). [stops] (visiting order), [planVersion] and
  /// [outcome] are set only on V2 deliveries.
  final DeliveryEngine? engine;
  final List<DeliveryStop>? stops;
  final int? planVersion;
  final DropOutcome? outcome;

  /// True for a V2 delivery, which has [stops], [planVersion] and [outcome].
  bool get isV2 => engine == DeliveryEngine.v2;

  factory DeliveryDetail.fromJson(Map<String, dynamic> json) => DeliveryDetail(
        summary: DeliverySummary.fromJson(json),
        deliverySteps: (json['deliverySteps'] as List<dynamic>?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList(growable: false) ??
            const [],
        proofs: (json['proofs'] as List<dynamic>?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList(growable: false) ??
            const [],
        fleetType: json['fleetType'] == null
            ? null
            : FleetType.fromJson(json['fleetType'] as Map<String, dynamic>),
        p2pDelivery: json['p2pDelivery'] == null
            ? null
            : Map<String, dynamic>.from(json['p2pDelivery'] as Map),
        courier: json['courier'] == null
            ? null
            : Map<String, dynamic>.from(json['courier'] as Map),
        engine: json['engine'] == null
            ? null
            : DeliveryEngine.fromWire(json['engine'] as String),
        stops: json['stops'] == null
            ? null
            : castList(json['stops'], DeliveryStop.fromJson),
        planVersion: json['planVersion'] as int?,
        outcome: json['outcome'] == null
            ? null
            : DropOutcome.fromWire(json['outcome'] as String),
      );
}

class CreateDeliveryResponse {
  CreateDeliveryResponse({
    required this.id,
    required this.status,
    this.totalWeight,
    this.totalValue,
    this.deliveryId,
    this.delivery,
    this.processor,
    this.reference,
    this.chargeCurrency,
    this.chargeAmount,
    this.authorizationUrl,
    this.checkoutUrl,
    this.engine,
    this.payment,
    this.quote,
  });

  final String id;
  final String status;
  final Object? totalWeight;
  final Object? totalValue;
  final String? deliveryId;
  final DeliverySummary? delivery;
  final String? processor;
  final String? reference;
  final String? chargeCurrency;
  final double? chargeAmount;
  final String? authorizationUrl;
  final String? checkoutUrl;

  /// `V2`. This, [payment] and [quote] are null when `externalReference`
  /// matched an older delivery.
  final String? engine;

  /// Your part of the payment.
  final DeliveryRequestPayment? payment;

  /// The whole delivery fee.
  final DeliveryRequestQuote? quote;

  factory CreateDeliveryResponse.fromJson(Map<String, dynamic> json) =>
      CreateDeliveryResponse(
        id: json['id'] as String,
        status: json['status'] as String,
        totalWeight: json['totalWeight'],
        totalValue: json['totalValue'],
        deliveryId: json['deliveryId'] as String?,
        delivery: json['delivery'] == null
            ? null
            : DeliverySummary.fromJson(
                json['delivery'] as Map<String, dynamic>),
        processor: json['processor'] as String?,
        reference: json['reference'] as String?,
        chargeCurrency: json['charge_currency'] as String?,
        chargeAmount: (json['charge_amount'] as num?)?.toDouble(),
        authorizationUrl: json['authorization_url'] as String?,
        checkoutUrl: json['checkout_url'] as String?,
        engine: json['engine'] as String?,
        payment: castData(json['payment'], DeliveryRequestPayment.fromJson),
        quote: castData(json['quote'], DeliveryRequestQuote.fromJson),
      );
}

/// What was taken from one wallet.
class DeliveryRequestDebit {
  const DeliveryRequestDebit({required this.amount, required this.covers});

  /// What left the wallet, in its own currency.
  final MoneyWire amount;

  /// The part of the charge it paid, in the delivery's currency.
  final MoneyWire covers;

  factory DeliveryRequestDebit.fromJson(Map<String, dynamic> json) =>
      DeliveryRequestDebit(
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
        covers: MoneyWire.fromJson(json['covers'] as Map<String, dynamic>),
      );
}

/// The package value taken with the fee (`payPackageValue`).
class DeliveryRequestPackageValue {
  const DeliveryRequestPackageValue(
      {required this.amount, required this.debits});

  final MoneyWire amount;
  final List<DeliveryRequestDebit> debits;

  factory DeliveryRequestPackageValue.fromJson(Map<String, dynamic> json) =>
      DeliveryRequestPackageValue(
        amount: MoneyWire.fromJson(json['amount'] as Map<String, dynamic>),
        debits: castList(json['debits'], DeliveryRequestDebit.fromJson),
      );
}

/// Your part of the payment of a `createDeliveryRequest`. A retry with the
/// same `idempotencyKey` can leave out every field but [status].
class DeliveryRequestPayment {
  const DeliveryRequestPayment({
    required this.status,
    this.method,
    this.walletChannel,
    this.reference,
    this.due,
    this.debits,
    this.packageValue,
  });

  /// `PAID` (also when you owe nothing) or `PENDING`: the `CHECKOUT` is not
  /// paid yet (open).
  final String status;

  /// How the delivery was paid: `WALLET`, `CHECKOUT` (open). A retry leaves it
  /// out when you owed nothing.
  final String? method;

  /// `MERCHANT` (open).
  final String? walletChannel;

  /// As in the `payment.*` webhooks.
  final String? reference;

  /// Your part of the delivery fee; 0 when the recipient pays it all.
  final MoneyWire? due;

  /// What was taken from each wallet.
  final List<DeliveryRequestDebit>? debits;
  final DeliveryRequestPackageValue? packageValue;

  factory DeliveryRequestPayment.fromJson(Map<String, dynamic> json) =>
      DeliveryRequestPayment(
        status: json['status'] as String,
        method: json['method'] as String?,
        walletChannel: json['walletChannel'] as String?,
        reference: json['reference'] as String?,
        due: castData(json['due'], MoneyWire.fromJson),
        debits: json['debits'] == null
            ? null
            : castList(json['debits'], DeliveryRequestDebit.fromJson),
        packageValue: castData(
            json['packageValue'], DeliveryRequestPackageValue.fromJson),
      );
}

class DeliveryRequestQuote {
  const DeliveryRequestQuote({required this.total});

  /// The whole delivery fee, whoever pays it, in the delivery's currency.
  final MoneyWire? total;

  factory DeliveryRequestQuote.fromJson(Map<String, dynamic> json) =>
      DeliveryRequestQuote(total: castData(json['total'], MoneyWire.fromJson));
}

class CancelDeliveryResponse {
  CancelDeliveryResponse({required this.delivery});

  final Map<String, String> delivery;

  factory CancelDeliveryResponse.fromJson(Map<String, dynamic> json) =>
      CancelDeliveryResponse(
        delivery: Map<String, String>.from(json['delivery'] as Map),
      );
}

/// The answer of `resendCollectionLink`.
class ResendCollectionLinkResponse {
  const ResendCollectionLinkResponse(
      {required this.sentTo, required this.expiresAt});

  /// Where the new link went: `SMS`, `WHATSAPP`, `EMAIL` (open). Ignore one you
  /// do not know.
  final List<String> sentTo;

  /// When the new link stops working (ISO 8601).
  final String expiresAt;

  factory ResendCollectionLinkResponse.fromJson(Map<String, dynamic> json) =>
      ResendCollectionLinkResponse(
        sentTo: (json['sentTo'] as List).cast<String>().toList(growable: false),
        expiresAt: json['expiresAt'] as String,
      );
}

class MerchantWallet {
  MerchantWallet({
    required this.id,
    required this.currencyCode,
    required this.balance,
    this.balanceDisplay,
  });

  final String id;
  final String currencyCode;
  final String balance;
  final DisplayMoney? balanceDisplay;

  factory MerchantWallet.fromJson(Map<String, dynamic> json) => MerchantWallet(
        id: json['id'] as String,
        currencyCode: json['currencyCode'] as String,
        balance: json['balance'] as String,
        balanceDisplay: json['balanceDisplay'] == null
            ? null
            : DisplayMoney.fromJson(
                json['balanceDisplay'] as Map<String, dynamic>),
      );
}

/// An amount of money: [minor] is integer minor units in a text.
class MinorAmount {
  const MinorAmount({required this.minor, required this.currency});

  final String minor;
  final String currency;

  factory MinorAmount.fromJson(Map<String, dynamic> json) => MinorAmount(
        minor: json['minor'] as String,
        currency: json['currency'] as String,
      );
}

class PaymentCheckoutResponse {
  PaymentCheckoutResponse({
    required this.processor,
    required this.reference,
    required this.chargeCurrency,
    required this.chargeAmount,
    this.authorizationUrl,
    this.checkoutUrl,
    this.credit,
  });

  final String processor;
  final String reference;
  final String chargeCurrency;
  final double chargeAmount;
  final String? authorizationUrl;
  final String? checkoutUrl;

  /// What your wallet gets when the payment is made.
  final MinorAmount? credit;

  factory PaymentCheckoutResponse.fromJson(Map<String, dynamic> json) =>
      PaymentCheckoutResponse(
        processor: json['processor'] as String,
        reference: json['reference'] as String,
        chargeCurrency: json['charge_currency'] as String,
        chargeAmount: (json['charge_amount'] as num).toDouble(),
        authorizationUrl: json['authorization_url'] as String?,
        checkoutUrl: json['checkout_url'] as String?,
        credit: castData(json['credit'], MinorAmount.fromJson),
      );
}

class StoreProfile {
  StoreProfile({required this.id, required this.name, required this.tag});

  final String id;
  final String name;
  final String tag;

  factory StoreProfile.fromJson(Map<String, dynamic> json) => StoreProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        tag: json['tag'] as String,
      );
}

class AccountSummary {
  AccountSummary({
    required this.userId,
    required this.countryCode,
    required this.displayCurrency,
    required this.merchantWalletCurrencyCode,
    required this.storeProfile,
  });

  final String userId;
  final String countryCode;
  final String displayCurrency;
  final String merchantWalletCurrencyCode;
  final StoreProfile? storeProfile;

  factory AccountSummary.fromJson(Map<String, dynamic> json) => AccountSummary(
        userId: json['userId'] as String,
        countryCode: json['countryCode'] as String,
        displayCurrency: json['displayCurrency'] as String,
        merchantWalletCurrencyCode:
            json['merchantWalletCurrencyCode'] as String,
        storeProfile: json['storeProfile'] == null
            ? null
            : StoreProfile.fromJson(
                json['storeProfile'] as Map<String, dynamic>),
      );
}

class ExchangeRateResponse {
  ExchangeRateResponse({
    required this.from,
    required this.to,
    required this.rate,
    this.isStale = false,
  });

  final String from;
  final String to;
  final double rate;
  final bool isStale;

  factory ExchangeRateResponse.fromJson(Map<String, dynamic> json) =>
      ExchangeRateResponse(
        from: json['from'] as String,
        to: json['to'] as String,
        rate: (json['rate'] as num).toDouble(),
        isStale: json['isStale'] as bool? ?? false,
      );
}

class ConvertCurrencyResponse {
  ConvertCurrencyResponse({
    required this.from,
    required this.to,
    required this.amount,
    required this.convertedAmount,
    required this.rate,
  });

  final String from;
  final String to;
  final double amount;
  final double convertedAmount;
  final double rate;

  factory ConvertCurrencyResponse.fromJson(Map<String, dynamic> json) =>
      ConvertCurrencyResponse(
        from: json['from'] as String,
        to: json['to'] as String,
        amount: (json['amount'] as num).toDouble(),
        convertedAmount: (json['convertedAmount'] as num).toDouble(),
        rate: (json['rate'] as num).toDouble(),
      );
}

class PaginatedMeta {
  PaginatedMeta({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory PaginatedMeta.fromJson(Map<String, dynamic> json) => PaginatedMeta(
        total: json['total'] as int,
        page: json['page'] as int,
        limit: json['limit'] as int,
        totalPages: json['totalPages'] as int,
      );
}

class ListDeliveriesResponse {
  ListDeliveriesResponse({required this.data, required this.meta});

  final List<DeliveryListItem> data;
  final PaginatedMeta meta;

  factory ListDeliveriesResponse.fromJson(Map<String, dynamic> json) =>
      ListDeliveriesResponse(
        data: castList(json['data'], DeliveryListItem.fromJson),
        meta: PaginatedMeta.fromJson(json['meta'] as Map<String, dynamic>),
      );
}

class WebhookEnvelope {
  WebhookEnvelope({required this.event, required this.data});

  final String event;
  final Map<String, dynamic> data;

  factory WebhookEnvelope.fromJson(Map<String, dynamic> json) =>
      WebhookEnvelope(
        event: json['event'] as String,
        data: Map<String, dynamic>.from(json['data'] as Map),
      );
}

bool isWebhookEvent(WebhookEnvelope envelope, String event) =>
    envelope.event == event;
