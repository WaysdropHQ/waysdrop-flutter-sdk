// Storefront webhook v2 events (API 3.1.0). Verify the signature of the raw
// body first; these types only describe a verified body.

import 'dart:convert';
import 'dart:typed_data';

import 'json.dart';
import 'multi_stop.dart';
import 'storefront_types.dart' show StorefrontPriceOffer;

/// The Storefront webhook v2 event types, in this order.
const storefrontWebhookEventTypes = <String>[
  'product.updated',
  'product.deleted',
  'inventory.updated',
  'offer.updated',
  'store.updated',
  'price_offer.updated',
];

final _eventTypes = storefrontWebhookEventTypes.toSet();

int _int(Object? v) => (v as num).toInt();
int? _intOrNull(Object? v) => (v as num?)?.toInt();

class StorefrontProductEventObject {
  const StorefrontProductEventObject({
    required this.id,
    required this.storeId,
    required this.slug,
    required this.sku,
    required this.name,
    required this.updatedAt,
    required this.status,
  });

  final String id;
  final String storeId;
  final String? slug;
  final String? sku;
  final String? name;
  final String updatedAt;

  /// `PUBLISHED` or `UNPUBLISHED` on `product.updated`, `DELETED` on
  /// `product.deleted`.
  final String status;

  factory StorefrontProductEventObject.fromJson(Map<String, dynamic> json) =>
      StorefrontProductEventObject(
        id: json['id'] as String,
        storeId: json['storeId'] as String,
        slug: json['slug'] as String?,
        sku: json['sku'] as String?,
        name: json['name'] as String?,
        updatedAt: json['updatedAt'] as String,
        status: json['status'] as String,
      );
}

/// [id] is `<branchId>:<item id>`: NOT a UUID, never parse it as one.
class StorefrontInventoryEventObject {
  const StorefrontInventoryEventObject({
    required this.id,
    required this.storeId,
    required this.branchId,
    required this.productId,
    required this.variantId,
    required this.sku,
    required this.available,
    required this.stockState,
    required this.updatedAt,
  });

  final String id;
  final String storeId;
  final String branchId;
  final String? productId;
  final String? variantId;
  final String? sku;
  final int? available;

  /// `IN_STOCK`, `LOW_STOCK`, `SOLD_OUT`, `UNLIMITED` (open).
  final String stockState;
  final String updatedAt;

  factory StorefrontInventoryEventObject.fromJson(Map<String, dynamic> json) =>
      StorefrontInventoryEventObject(
        id: json['id'] as String,
        storeId: json['storeId'] as String,
        branchId: json['branchId'] as String,
        productId: json['productId'] as String?,
        variantId: json['variantId'] as String?,
        sku: json['sku'] as String?,
        available: _intOrNull(json['available']),
        stockState: json['stockState'] as String,
        updatedAt: json['updatedAt'] as String,
      );
}

class StorefrontOfferEventObject {
  const StorefrontOfferEventObject({
    required this.id,
    required this.storeId,
    required this.title,
    required this.live,
    required this.endsAt,
    required this.updatedAt,
  });

  final String id;
  final String storeId;
  final String? title;
  final bool live;
  final String? endsAt;
  final String updatedAt;

  factory StorefrontOfferEventObject.fromJson(Map<String, dynamic> json) =>
      StorefrontOfferEventObject(
        id: json['id'] as String,
        storeId: json['storeId'] as String,
        title: json['title'] as String?,
        live: json['live'] as bool,
        endsAt: json['endsAt'] as String?,
        updatedAt: json['updatedAt'] as String,
      );
}

/// On `store.updated`, read every list in [reload] again (`products`,
/// `inventory`, `offers`).
class StorefrontStoreEventObject {
  const StorefrontStoreEventObject({
    required this.id,
    required this.name,
    required this.reload,
    required this.updatedAt,
  });

  final String id;
  final String? name;
  final List<String> reload;
  final String updatedAt;

  factory StorefrontStoreEventObject.fromJson(Map<String, dynamic> json) =>
      StorefrontStoreEventObject(
        id: json['id'] as String,
        name: json['name'] as String?,
        reload: (json['reload'] as List).cast<String>().toList(growable: false),
        updatedAt: json['updatedAt'] as String,
      );
}

/// A price offer after one change. It never says who the shopper is.
class StorefrontPriceOfferEventObject {
  const StorefrontPriceOfferEventObject({
    required this.id,
    required this.storeId,
    required this.productId,
    required this.variantId,
    required this.quantity,
    required this.status,
    required this.turn,
    required this.listUnitPrice,
    required this.lastUnitPrice,
    required this.agreedUnitPrice,
    required this.replyBy,
    required this.holdUntil,
    required this.updatedAt,
  });

  final String id;
  final String storeId;
  final String productId;
  final String? variantId;
  final int quantity;

  /// As [StorefrontPriceOffer.status] (open).
  final String status;

  /// Who answers next: `SHOPPER`, `STORE`, or null.
  final String? turn;
  final MoneyWire listUnitPrice;

  /// The last price for one that either side named.
  final MoneyWire lastUnitPrice;
  final MoneyWire? agreedUnitPrice;
  final String? replyBy;
  final String? holdUntil;
  final String updatedAt;

  factory StorefrontPriceOfferEventObject.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferEventObject(
        id: json['id'] as String,
        storeId: json['storeId'] as String,
        productId: json['productId'] as String,
        variantId: json['variantId'] as String?,
        quantity: _int(json['quantity']),
        status: json['status'] as String,
        turn: json['turn'] as String?,
        listUnitPrice:
            MoneyWire.fromJson(json['listUnitPrice'] as Map<String, dynamic>),
        lastUnitPrice:
            MoneyWire.fromJson(json['lastUnitPrice'] as Map<String, dynamic>),
        agreedUnitPrice: castData(json['agreedUnitPrice'], MoneyWire.fromJson),
        replyBy: json['replyBy'] as String?,
        holdUntil: json['holdUntil'] as String?,
        updatedAt: json['updatedAt'] as String,
      );
}

/// The v2 envelope, keyed by `type`: switch over the sealed subclasses.
sealed class StorefrontWebhookEvent {
  const StorefrontWebhookEvent({
    required this.id,
    required this.apiVersion,
    required this.createdAt,
    required this.livemode,
    required this.accountId,
    required this.sequence,
  });

  final String id;
  final String apiVersion;
  final String createdAt;
  final bool livemode;

  /// `account.id`.
  final String accountId;
  final int sequence;

  /// One of [storefrontWebhookEventTypes].
  String get type;

  /// Throws [FormatException] for a body that is not a Storefront v2 event.
  factory StorefrontWebhookEvent.fromJson(Map<String, dynamic> json) {
    final type = json['type'];
    final object = ((json['data'] as Map<String, dynamic>)['object'])
        as Map<String, dynamic>;
    final envelope = (
      id: json['id'] as String,
      apiVersion: json['apiVersion'] as String,
      createdAt: json['createdAt'] as String,
      livemode: json['livemode'] as bool,
      accountId: (json['account'] as Map<String, dynamic>)['id'] as String,
      sequence: _int(json['sequence']),
    );
    switch (type) {
      case 'product.updated':
        return StorefrontProductUpdatedEvent._(
            envelope, StorefrontProductEventObject.fromJson(object));
      case 'product.deleted':
        return StorefrontProductDeletedEvent._(
            envelope, StorefrontProductEventObject.fromJson(object));
      case 'inventory.updated':
        return StorefrontInventoryUpdatedEvent._(
            envelope, StorefrontInventoryEventObject.fromJson(object));
      case 'offer.updated':
        return StorefrontOfferUpdatedEvent._(
            envelope, StorefrontOfferEventObject.fromJson(object));
      case 'store.updated':
        return StorefrontStoreUpdatedEvent._(
            envelope, StorefrontStoreEventObject.fromJson(object));
      case 'price_offer.updated':
        return StorefrontPriceOfferUpdatedEvent._(
            envelope, StorefrontPriceOfferEventObject.fromJson(object));
      default:
        throw FormatException('Not a Storefront webhook event: $type');
    }
  }
}

typedef _Envelope = ({
  String id,
  String apiVersion,
  String createdAt,
  bool livemode,
  String accountId,
  int sequence,
});

final class StorefrontProductUpdatedEvent extends StorefrontWebhookEvent {
  StorefrontProductUpdatedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontProductEventObject object;

  @override
  String get type => 'product.updated';
}

final class StorefrontProductDeletedEvent extends StorefrontWebhookEvent {
  StorefrontProductDeletedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontProductEventObject object;

  @override
  String get type => 'product.deleted';
}

final class StorefrontInventoryUpdatedEvent extends StorefrontWebhookEvent {
  StorefrontInventoryUpdatedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontInventoryEventObject object;

  @override
  String get type => 'inventory.updated';
}

final class StorefrontOfferUpdatedEvent extends StorefrontWebhookEvent {
  StorefrontOfferUpdatedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontOfferEventObject object;

  @override
  String get type => 'offer.updated';
}

final class StorefrontStoreUpdatedEvent extends StorefrontWebhookEvent {
  StorefrontStoreUpdatedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontStoreEventObject object;

  @override
  String get type => 'store.updated';
}

final class StorefrontPriceOfferUpdatedEvent extends StorefrontWebhookEvent {
  StorefrontPriceOfferUpdatedEvent._(_Envelope e, this.object)
      : super(
            id: e.id,
            apiVersion: e.apiVersion,
            createdAt: e.createdAt,
            livemode: e.livemode,
            accountId: e.accountId,
            sequence: e.sequence);

  final StorefrontPriceOfferEventObject object;

  @override
  String get type => 'price_offer.updated';
}

/// Decode a verified raw body into the typed event. Throws [FormatException]
/// for a body that is not a Storefront v2 event.
StorefrontWebhookEvent parseStorefrontWebhookEvent(Uint8List rawBody) {
  final decoded = jsonDecode(utf8.decode(rawBody));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Expected a JSON object');
  }
  return StorefrontWebhookEvent.fromJson(decoded);
}

/// True when [event] (a decoded JSON event) is a map whose `type` is a
/// Storefront event type, and is [type] when given. A type check only (O(1)):
/// it never looks at `data` and does not verify the signature, so verify the
/// raw body first.
bool isStorefrontWebhookEvent(Object? event, [String? type]) {
  if (event is! Map) return false;
  final kind = event['type'];
  return kind is String &&
      _eventTypes.contains(kind) &&
      (type == null || kind == type);
}
