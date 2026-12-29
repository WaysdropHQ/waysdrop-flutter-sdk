// Types of the Storefront API (`client.storefront`, `/api/stores`, API 3.1.0),
// field for field the same as the Node SDK's `src/storefront.ts`.
//
// - A field the API sends as `null` is nullable. An optional request field is
//   left out of the JSON when unset (never sent as `null`).
// - Money is [MoneyWire] (integer minor units in a string, never a float).
// - Enums the server sends back are open: the fields are `String` (the
//   documentation lists the known values), so an unknown value never fails a
//   parse. Request enums are closed.
// - Request shapes that name exactly one thing (a stock row's identifier, a
//   bag item, a delivery, a sign-in contact) are factories or sealed classes,
//   so an invalid combination cannot be written.

import 'json.dart';
import 'multi_stop.dart';

// ---------------------------------------------------------------- helpers

int _int(Object? v) => (v as num).toInt();
int? _intOrNull(Object? v) => (v as num?)?.toInt();
double _double(Object? v) => (v as num).toDouble();
double? _doubleOrNull(Object? v) => (v as num?)?.toDouble();

List<String> _strings(Object? v) =>
    (v as List).cast<String>().toList(growable: false);

MoneyWire? _money(Object? v) => castData(v, MoneyWire.fromJson);

List<T> _list<T>(Object? v, T Function(Map<String, dynamic>) fromJson) =>
    castList(v, fromJson);

/// The JSON of a request map without its unset (null) values.
Map<String, dynamic> _compact(Map<String, Object?> input) => {
      for (final e in input.entries)
        if (e.value != null) e.key: e.value
    };

// ---------------------------------------------------------------- paging

/// The paging block of a list answer. [nextCursor] is null on the last page.
class StorefrontPageInfo {
  const StorefrontPageInfo({required this.limit, required this.nextCursor});

  final int limit;
  final String? nextCursor;

  factory StorefrontPageInfo.fromJson(Map<String, dynamic> json) =>
      StorefrontPageInfo(
        limit: _int(json['limit']),
        nextCursor: json['nextCursor'] as String?,
      );
}

/// One page of a list: pass [page]`.nextCursor` back as `cursor`.
class StorefrontPage<T> {
  const StorefrontPage({required this.items, required this.page});

  final List<T> items;
  final StorefrontPageInfo page;

  factory StorefrontPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemFromJson,
  ) =>
      StorefrontPage(
        items: _list(json['items'], itemFromJson),
        page: StorefrontPageInfo.fromJson(json['page'] as Map<String, dynamic>),
      );
}

// ---------------------------------------------------------------- shared shapes

class StorefrontImageSize {
  const StorefrontImageSize(
      {required this.width, required this.webp, required this.avif});

  final int width;
  final String webp;
  final String avif;

  factory StorefrontImageSize.fromJson(Map<String, dynamic> json) =>
      StorefrontImageSize(
        width: _int(json['width']),
        webp: json['webp'] as String,
        avif: json['avif'] as String,
      );
}

/// A picture with its resized copies.
class StorefrontImage {
  const StorefrontImage({
    required this.url,
    required this.width,
    required this.height,
    required this.sizes,
  });

  final String url;
  final int? width;
  final int? height;
  final List<StorefrontImageSize> sizes;

  factory StorefrontImage.fromJson(Map<String, dynamic> json) =>
      StorefrontImage(
        url: json['url'] as String,
        width: _intOrNull(json['width']),
        height: _intOrNull(json['height']),
        sizes: _list(json['sizes'], StorefrontImageSize.fromJson),
      );
}

/// One day's opening times (`HH:mm`). [day] is `SUNDAY` .. `SATURDAY`.
class StorefrontOpeningDay {
  const StorefrontOpeningDay(
      {required this.day, required this.opens, required this.closes});

  final String day;
  final String opens;
  final String closes;

  factory StorefrontOpeningDay.fromJson(Map<String, dynamic> json) =>
      StorefrontOpeningDay(
        day: json['day'] as String,
        opens: json['opens'] as String,
        closes: json['closes'] as String,
      );
}

/// Opening state, shared by a store and a branch. [openNow] is null when unknown.
class StorefrontHours {
  const StorefrontHours({
    required this.openNow,
    required this.takingOrders,
    required this.opensAt,
    required this.timezone,
    required this.openingHours,
    this.closedUntil,
  });

  final bool? openNow;

  /// False while suspended, switched off or "Unavailable", and during a
  /// planned holiday.
  final bool takingOrders;
  final String? opensAt;

  /// During a holiday the store or branch planned: when it opens again; else
  /// null.
  final String? closedUntil;
  final String timezone;
  final List<StorefrontOpeningDay> openingHours;

  factory StorefrontHours.fromJson(Map<String, dynamic> json) =>
      StorefrontHours(
        openNow: json['openNow'] as bool?,
        takingOrders: json['takingOrders'] as bool,
        opensAt: json['opensAt'] as String?,
        timezone: json['timezone'] as String,
        openingHours:
            _list(json['openingHours'], StorefrontOpeningDay.fromJson),
        closedUntil: json['closedUntil'] as String?,
      );
}

class StorefrontSupport {
  const StorefrontSupport({required this.email, required this.phone});

  final String? email;
  final String? phone;

  factory StorefrontSupport.fromJson(Map<String, dynamic> json) =>
      StorefrontSupport(
          email: json['email'] as String?, phone: json['phone'] as String?);
}

class StorefrontStoreReturnPolicy {
  const StorefrontStoreReturnPolicy({
    required this.accepted,
    required this.windowDays,
    required this.note,
    required this.paidBy,
    required this.storeShareBps,
  });

  final bool accepted;
  final int? windowDays;
  final String? note;

  /// `STORE`, `CUSTOMER`, `SPLIT` (open).
  final String? paidBy;
  final int? storeShareBps;

  factory StorefrontStoreReturnPolicy.fromJson(Map<String, dynamic> json) =>
      StorefrontStoreReturnPolicy(
        accepted: json['accepted'] as bool,
        windowDays: _intOrNull(json['windowDays']),
        note: json['note'] as String?,
        paidBy: json['paidBy'] as String?,
        storeShareBps: _intOrNull(json['storeShareBps']),
      );
}

/// A store's profile (`GET /api/stores`, `GET /api/stores/{storeId}`).
class StorefrontStore {
  const StorefrontStore({
    required this.hours,
    required this.id,
    required this.name,
    required this.tag,
    required this.tagline,
    required this.logo,
    required this.description,
    required this.currency,
    required this.support,
    required this.returnPolicy,
    required this.updatedAt,
  });

  /// Opening state (`openNow`, `takingOrders`, `opensAt`, `closedUntil`,
  /// `timezone`, `openingHours`).
  final StorefrontHours hours;
  final String id;
  final String? name;
  final String? tag;
  final String? tagline;
  final StorefrontImage? logo;
  final String? description;
  final String currency;
  final StorefrontSupport support;
  final StorefrontStoreReturnPolicy? returnPolicy;
  final String updatedAt;

  factory StorefrontStore.fromJson(Map<String, dynamic> json) =>
      StorefrontStore(
        hours: StorefrontHours.fromJson(json),
        id: json['id'] as String,
        name: json['name'] as String?,
        tag: json['tag'] as String?,
        tagline: json['tagline'] as String?,
        logo: castData(json['logo'], StorefrontImage.fromJson),
        description: json['description'] as String?,
        currency: json['currency'] as String,
        support:
            StorefrontSupport.fromJson(json['support'] as Map<String, dynamic>),
        returnPolicy: castData(
            json['returnPolicy'], StorefrontStoreReturnPolicy.fromJson),
        updatedAt: json['updatedAt'] as String,
      );
}

class StorefrontBranchAddress {
  const StorefrontBranchAddress({
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.countryCode,
  });

  final String line1;
  final String? line2;
  final String? city;
  final String? state;
  final String? postalCode;
  final String country;
  final String? countryCode;

  factory StorefrontBranchAddress.fromJson(Map<String, dynamic> json) =>
      StorefrontBranchAddress(
        line1: json['line1'] as String,
        line2: json['line2'] as String?,
        city: json['city'] as String?,
        state: json['state'] as String?,
        postalCode: json['postalCode'] as String?,
        country: json['country'] as String,
        countryCode: json['countryCode'] as String?,
      );
}

class StorefrontLatLng {
  const StorefrontLatLng({required this.lat, required this.lng, double? lon})
      : lon = lon ?? lng;

  final double lat;
  final double lng;

  /// The same as [lng], named as in delivery addresses.
  final double lon;

  factory StorefrontLatLng.fromJson(Map<String, dynamic> json) =>
      StorefrontLatLng(
          lat: _double(json['lat']),
          lng: _double(json['lng']),
          lon: _doubleOrNull(json['lon']));
}

class StorefrontBranch {
  const StorefrontBranch({
    required this.hours,
    required this.id,
    required this.name,
    required this.main,
    required this.address,
    required this.location,
    required this.pickup,
    required this.updatedAt,
  });

  final StorefrontHours hours;
  final String id;
  final String? name;
  final bool main;
  final StorefrontBranchAddress? address;
  final StorefrontLatLng? location;
  final bool pickup;
  final String updatedAt;

  factory StorefrontBranch.fromJson(Map<String, dynamic> json) =>
      StorefrontBranch(
        hours: StorefrontHours.fromJson(json),
        id: json['id'] as String,
        name: json['name'] as String?,
        main: json['main'] as bool,
        address: castData(json['address'], StorefrontBranchAddress.fromJson),
        location: castData(json['location'], StorefrontLatLng.fromJson),
        pickup: json['pickup'] as bool,
        updatedAt: json['updatedAt'] as String,
      );
}

/// A key and a value: a product attribute, and a `tags` filter of `listProducts`.
class StorefrontAttribute {
  const StorefrontAttribute({required this.key, required this.value});

  final String key;
  final String value;

  factory StorefrontAttribute.fromJson(Map<String, dynamic> json) =>
      StorefrontAttribute(
          key: json['key'] as String, value: json['value'] as String);

  Map<String, dynamic> toJson() => {'key': key, 'value': value};
}

class StorefrontProductOption {
  const StorefrontProductOption({required this.name, required this.values});

  final String name;
  final List<String> values;

  factory StorefrontProductOption.fromJson(Map<String, dynamic> json) =>
      StorefrontProductOption(
          name: json['name'] as String, values: _strings(json['values']));

  Map<String, dynamic> toJson() => {'name': name, 'values': values};
}

class StorefrontVariant {
  const StorefrontVariant({
    required this.id,
    required this.sku,
    required this.options,
    required this.image,
    required this.price,
    required this.compareAt,
    required this.offerEndsAt,
    required this.currency,
    required this.available,
    required this.stockState,
  });

  final String? id;
  final String? sku;
  final Map<String, String> options;
  final StorefrontImage? image;
  final MoneyWire price;
  final MoneyWire? compareAt;
  final String? offerEndsAt;
  final String currency;
  final int? available;

  /// `IN_STOCK`, `LOW_STOCK`, `SOLD_OUT`, `UNLIMITED` (open).
  final String stockState;

  factory StorefrontVariant.fromJson(Map<String, dynamic> json) =>
      StorefrontVariant(
        id: json['id'] as String?,
        sku: json['sku'] as String?,
        options: Map<String, String>.from(json['options'] as Map),
        image: castData(json['image'], StorefrontImage.fromJson),
        price: MoneyWire.fromJson(json['price'] as Map<String, dynamic>),
        compareAt: _money(json['compareAt']),
        offerEndsAt: json['offerEndsAt'] as String?,
        currency: json['currency'] as String,
        available: _intOrNull(json['available']),
        stockState: json['stockState'] as String,
      );
}

class StorefrontProduct {
  const StorefrontProduct({
    required this.id,
    required this.slug,
    required this.name,
    required this.sku,
    required this.description,
    required this.images,
    required this.category,
    required this.attributes,
    required this.options,
    required this.variants,
    required this.needsChoices,
    this.takesPriceOffers = false,
    this.condition,
    required this.weightGrams,
    required this.updatedAt,
  });

  final String id;
  final String slug;
  final String name;
  final String? sku;
  final String? description;
  final List<StorefrontImage> images;
  final List<String> category;
  final List<StorefrontAttribute> attributes;
  final List<StorefrontProductOption> options;
  final List<StorefrontVariant> variants;
  final bool needsChoices;

  /// A signed-in shopper can offer a lower price now (`priceOffers.make`).
  final bool takesPriceOffers;

  /// `NEW` or `USED` (open); null when the store has not said.
  final String? condition;
  final int weightGrams;
  final String updatedAt;

  factory StorefrontProduct.fromJson(Map<String, dynamic> json) =>
      StorefrontProduct(
        id: json['id'] as String,
        slug: json['slug'] as String,
        name: json['name'] as String,
        sku: json['sku'] as String?,
        description: json['description'] as String?,
        images: _list(json['images'], StorefrontImage.fromJson),
        category: _strings(json['category']),
        attributes: _list(json['attributes'], StorefrontAttribute.fromJson),
        options: _list(json['options'], StorefrontProductOption.fromJson),
        variants: _list(json['variants'], StorefrontVariant.fromJson),
        needsChoices: json['needsChoices'] as bool,
        takesPriceOffers: json['takesPriceOffers'] as bool,
        condition: json['condition'] as String?,
        weightGrams: _int(json['weightGrams']),
        updatedAt: json['updatedAt'] as String,
      );
}

// ---------------------------------------------------------------- offers

class StorefrontBuyGet {
  const StorefrontBuyGet({required this.buy, required this.get});

  final int buy;
  final int get;

  factory StorefrontBuyGet.fromJson(Map<String, dynamic> json) =>
      StorefrontBuyGet(buy: _int(json['buy']), get: _int(json['get']));
}

class StorefrontOfferTier {
  const StorefrontOfferTier({
    required this.minQuantity,
    required this.minSpend,
    required this.percentOff,
    required this.amountOff,
  });

  final int? minQuantity;
  final MoneyWire? minSpend;
  final String? percentOff;
  final MoneyWire? amountOff;

  factory StorefrontOfferTier.fromJson(Map<String, dynamic> json) =>
      StorefrontOfferTier(
        minQuantity: _intOrNull(json['minQuantity']),
        minSpend: _money(json['minSpend']),
        percentOff: json['percentOff'] as String?,
        amountOff: _money(json['amountOff']),
      );
}

class StorefrontOfferGift {
  const StorefrontOfferGift(
      {required this.productId, required this.name, required this.unitsLeft});

  final String productId;
  final String name;
  final int? unitsLeft;

  factory StorefrontOfferGift.fromJson(Map<String, dynamic> json) =>
      StorefrontOfferGift(
        productId: json['productId'] as String,
        name: json['name'] as String,
        unitsLeft: _intOrNull(json['unitsLeft']),
      );
}

class StorefrontOfferProduct {
  const StorefrontOfferProduct({required this.id, required this.name});

  final String id;
  final String name;

  factory StorefrontOfferProduct.fromJson(Map<String, dynamic> json) =>
      StorefrontOfferProduct(
          id: json['id'] as String, name: json['name'] as String);
}

class StorefrontOffer {
  const StorefrontOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.note,
    required this.name,
    required this.description,
    required this.kind,
    required this.appliesTo,
    required this.percentOff,
    required this.amountOff,
    required this.maxDiscount,
    required this.buyGet,
    required this.tiers,
    required this.gift,
    required this.minSpend,
    required this.maxSpend,
    required this.products,
    required this.audience,
    required this.endsAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? note;
  final String? name;
  final String? description;

  /// `DISCOUNT`, `BXGY`, `QTY_TIERS`, `SPEND_TIERS`, `GIFT`, `FREE_DELIVERY` (open).
  final String kind;

  /// `ITEMS`, `DELIVERY_FEE`, `SERVICE_FEE` (open).
  final String appliesTo;
  final String? percentOff;
  final MoneyWire? amountOff;
  final MoneyWire? maxDiscount;
  final StorefrontBuyGet? buyGet;
  final List<StorefrontOfferTier> tiers;
  final StorefrontOfferGift? gift;
  final MoneyWire? minSpend;
  final MoneyWire? maxSpend;
  final List<StorefrontOfferProduct> products;

  /// `EVERYONE`, `PAST_BUYERS` (open). Only these two are listed.
  final String audience;
  final String? endsAt;

  factory StorefrontOffer.fromJson(Map<String, dynamic> json) =>
      StorefrontOffer(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        note: json['note'] as String?,
        name: json['name'] as String?,
        description: json['description'] as String?,
        kind: json['kind'] as String,
        appliesTo: json['appliesTo'] as String,
        percentOff: json['percentOff'] as String?,
        amountOff: _money(json['amountOff']),
        maxDiscount: _money(json['maxDiscount']),
        buyGet: castData(json['buyGet'], StorefrontBuyGet.fromJson),
        tiers: _list(json['tiers'], StorefrontOfferTier.fromJson),
        gift: castData(json['gift'], StorefrontOfferGift.fromJson),
        minSpend: _money(json['minSpend']),
        maxSpend: _money(json['maxSpend']),
        products: _list(json['products'], StorefrontOfferProduct.fromJson),
        audience: json['audience'] as String,
        endsAt: json['endsAt'] as String?,
      );
}

// ---------------------------------------------------------------- stock

class StorefrontBranchStock {
  const StorefrontBranchStock({
    required this.productId,
    required this.variantId,
    required this.sku,
    required this.available,
    required this.stockState,
    this.branchProductId,
    this.branchVariantId,
  });

  /// The store's product id; null when only the branch sells it.
  final String? productId;

  /// The store's variant id; also null for a product without variants.
  final String? variantId;

  /// This branch's own id for the product; the API always sends it. To sell
  /// from this branch, quote and order with [branchVariantId], or with this one
  /// when that is null. The store's own ids sell from the main store.
  final String? branchProductId;

  /// This branch's own id for the variant; null for a product without variants.
  final String? branchVariantId;
  final String? sku;
  final int? available;

  /// `IN_STOCK`, `LOW_STOCK`, `SOLD_OUT`, `UNLIMITED` (open).
  final String stockState;

  factory StorefrontBranchStock.fromJson(Map<String, dynamic> json) =>
      StorefrontBranchStock(
        productId: json['productId'] as String?,
        variantId: json['variantId'] as String?,
        sku: json['sku'] as String?,
        available: _intOrNull(json['available']),
        stockState: json['stockState'] as String,
        branchProductId: json['branchProductId'] as String?,
        branchVariantId: json['branchVariantId'] as String?,
      );
}

/// One row of a stock push: exactly one of `sku`, `variantId`, `productId`
/// (one factory each), the new `available` count, and the `expected` count you
/// last read (compare-and-set on the listed `available`, min(product, variant)
/// for a variant capped by its product, read under the lock: a sale on
/// Waysdrop since then is reported as a `CONFLICT` row, never overwritten).
final class StorefrontStockRow {
  const StorefrontStockRow._(
      this._idField, this._idValue, this.available, this.expected);

  const StorefrontStockRow.bySku(String sku,
      {required int available, int? expected})
      : this._('sku', sku, available, expected);

  const StorefrontStockRow.byVariantId(String variantId,
      {required int available, int? expected})
      : this._('variantId', variantId, available, expected);

  const StorefrontStockRow.byProductId(String productId,
      {required int available, int? expected})
      : this._('productId', productId, available, expected);

  final String _idField;
  final String _idValue;
  final int available;
  final int? expected;

  Map<String, dynamic> toJson() => {
        _idField: _idValue,
        'available': available,
        if (expected != null) 'expected': expected,
      };
}

class StorefrontStockRowError {
  const StorefrontStockRowError({required this.code, required this.message});

  /// `STOCK_CHANGED`, `NOT_FOUND`, `AMBIGUOUS_SKU`, `VARIANT_REQUIRED`,
  /// `DUPLICATE_ROW`, `ONE_IDENTIFIER`, `TRY_AGAIN`, `REFUSED` (open).
  final String code;
  final String message;

  factory StorefrontStockRowError.fromJson(Map<String, dynamic> json) =>
      StorefrontStockRowError(
          code: json['code'] as String, message: json['message'] as String);
}

class StorefrontStockResult {
  const StorefrontStockResult({
    required this.index,
    required this.status,
    required this.available,
    required this.error,
  });

  final int index;

  /// `UPDATED`, `UNCHANGED`, `CONFLICT`, `FAILED` (open).
  final String status;

  /// The count now; on `CONFLICT`, the current listed `available`, read under
  /// the lock.
  final int? available;
  final StorefrontStockRowError? error;

  factory StorefrontStockResult.fromJson(Map<String, dynamic> json) =>
      StorefrontStockResult(
        index: _int(json['index']),
        status: json['status'] as String,
        available: _intOrNull(json['available']),
        error: castData(json['error'], StorefrontStockRowError.fromJson),
      );
}

/// The answer is 200 even when rows fail: read each row's `status`.
class StorefrontStockPushResult {
  const StorefrontStockPushResult({
    required this.updated,
    required this.unchanged,
    required this.conflicts,
    required this.failed,
    required this.items,
  });

  final int updated;
  final int unchanged;
  final int conflicts;
  final int failed;
  final List<StorefrontStockResult> items;

  factory StorefrontStockPushResult.fromJson(Map<String, dynamic> json) =>
      StorefrontStockPushResult(
        updated: _int(json['updated']),
        unchanged: _int(json['unchanged']),
        conflicts: _int(json['conflicts']),
        failed: _int(json['failed']),
        items: _list(json['items'], StorefrontStockResult.fromJson),
      );
}

// ---------------------------------------------------------------- product sync

/// A price: integer minor units in a string, and the store's currency.
class StorefrontSyncPrice {
  const StorefrontSyncPrice(
      {required this.amountMinor, required this.currency});

  final String amountMinor;
  final String currency;

  Map<String, dynamic> toJson() =>
      {'amountMinor': amountMinor, 'currency': currency};
}

class StorefrontSyncVariant {
  const StorefrontSyncVariant(
      {this.sku, required this.options, this.price, this.image});

  final String? sku;

  /// Option name to value; always sent (`{}` when empty).
  final Map<String, String> options;
  final StorefrontSyncPrice? price;
  final String? image;

  Map<String, dynamic> toJson() => _compact({
        'sku': sku,
        'options': options,
        'price': price?.toJson(),
        'image': image,
      });
}

enum StorefrontSyncStatus {
  published('PUBLISHED'),
  unpublished('UNPUBLISHED');

  const StorefrontSyncStatus(this.wire);
  final String wire;
}

/// New or used. [clear] removes what the product says; leaving the field out
/// keeps it.
enum StorefrontSyncCondition {
  newItem('NEW'),
  used('USED'),
  clear(null);

  const StorefrontSyncCondition(this.wire);
  final String? wire;
}

/// One product of a sync, keyed by [sku]. Unset fields are left out.
class StorefrontSyncProduct {
  const StorefrontSyncProduct({
    required this.sku,
    this.name,
    this.description,
    this.price,
    this.images,
    this.category,
    this.weightGrams,
    this.attributes,
    this.options,
    this.variants,
    this.status,
    this.condition,
  });

  final String sku;
  final String? name;
  final String? description;
  final StorefrontSyncPrice? price;
  final List<String>? images;
  final List<String>? category;
  final int? weightGrams;
  final List<StorefrontAttribute>? attributes;
  final List<StorefrontProductOption>? options;
  final List<StorefrontSyncVariant>? variants;
  final StorefrontSyncStatus? status;
  final StorefrontSyncCondition? condition;

  Map<String, dynamic> toJson() => {
        ..._compact({
          'sku': sku,
          'name': name,
          'description': description,
          'price': price?.toJson(),
          'images': images,
          'category': category,
          'weightGrams': weightGrams,
          'attributes': attributes?.map((a) => a.toJson()).toList(),
          'options': options?.map((o) => o.toJson()).toList(),
          'variants': variants?.map((v) => v.toJson()).toList(),
          'status': status?.wire,
        }),
        // Added after: a `null` here is sent, and clears it.
        if (condition case final condition?) 'condition': condition.wire,
      };
}

class StorefrontProductSyncRequest {
  const StorefrontProductSyncRequest({this.branchId, required this.products});

  final String? branchId;
  final List<StorefrontSyncProduct> products;

  Map<String, dynamic> toJson() => _compact({
        'branchId': branchId,
        'products': products.map((p) => p.toJson()).toList(),
      });
}

class StorefrontSyncRowError {
  const StorefrontSyncRowError({required this.code, required this.message});

  /// `FIELDS_REQUIRED`, `PRICE_REQUIRED`, `PRICE_TOO_PRECISE`,
  /// `CURRENCY_MISMATCH`, `ATTRIBUTES_INVALID`, `OPTIONS_AND_VARIANTS`,
  /// `OPTION_TYPES_CHANGED`, `VARIANT_OPTIONS`, `VARIANT_SKU_REPEATED`,
  /// `VARIANT_IMAGE`, `IMAGE_HOST_NOT_ALLOWED`, `IMAGE_REFUSED`,
  /// `SKU_OF_DELETED_PRODUCT`, `DUPLICATE_ROW`, `TRY_AGAIN`, `REFUSED` (open).
  final String code;
  final String message;

  factory StorefrontSyncRowError.fromJson(Map<String, dynamic> json) =>
      StorefrontSyncRowError(
          code: json['code'] as String, message: json['message'] as String);
}

class StorefrontSyncResult {
  const StorefrontSyncResult({
    required this.index,
    required this.sku,
    required this.status,
    required this.productId,
    required this.imagesPending,
    required this.error,
  });

  final int index;
  final String sku;

  /// `CREATED`, `UPDATED`, `UNCHANGED`, `FAILED` (open).
  final String status;
  final String? productId;
  final bool imagesPending;
  final StorefrontSyncRowError? error;

  factory StorefrontSyncResult.fromJson(Map<String, dynamic> json) =>
      StorefrontSyncResult(
        index: _int(json['index']),
        sku: json['sku'] as String,
        status: json['status'] as String,
        productId: json['productId'] as String?,
        imagesPending: json['imagesPending'] as bool,
        error: castData(json['error'], StorefrontSyncRowError.fromJson),
      );
}

/// The answer is 200 even when rows fail: read each row's `status`.
class StorefrontProductSyncResult {
  const StorefrontProductSyncResult({
    required this.created,
    required this.updated,
    required this.unchanged,
    required this.failed,
    required this.items,
  });

  final int created;
  final int updated;
  final int unchanged;
  final int failed;
  final List<StorefrontSyncResult> items;

  factory StorefrontProductSyncResult.fromJson(Map<String, dynamic> json) =>
      StorefrontProductSyncResult(
        created: _int(json['created']),
        updated: _int(json['updated']),
        unchanged: _int(json['unchanged']),
        failed: _int(json['failed']),
        items: _list(json['items'], StorefrontSyncResult.fromJson),
      );
}

// ---------------------------------------------------------------- bag, delivery, quote

/// A delivery address. Every field is optional; unset ones are omitted.
class StorefrontAddressInput {
  const StorefrontAddressInput({
    this.label,
    this.address,
    this.floor,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
    this.additionalNote,
    this.lat,
    this.lon,
    this.googlePlaceId,
    this.pinSource,
    this.gpsAccuracyM,
    this.gpsFixAt,
  });

  final String? label;
  final String? address;
  final String? floor;
  final String? contactName;
  final String? contactPhone;
  final String? contactEmail;
  final String? additionalNote;
  final double? lat;

  /// `lon`, not `lng`.
  final double? lon;
  final String? googlePlaceId;
  final AddressPinSource? pinSource;
  final int? gpsAccuracyM;

  /// ISO 8601.
  final String? gpsFixAt;

  Map<String, dynamic> toJson() => _compact({
        'label': label,
        'address': address,
        'floor': floor,
        'contactName': contactName,
        'contactPhone': contactPhone,
        'contactEmail': contactEmail,
        'additionalNote': additionalNote,
        'lat': lat,
        'lon': lon,
        'googlePlaceId': googlePlaceId,
        'pinSource': pinSource?.wire,
        'gpsAccuracyM': gpsAccuracyM,
        'gpsFixAt': gpsFixAt,
      });
}

/// A product option choice on a bag item.
class StorefrontBagItemOption {
  const StorefrontBagItemOption(
      {required this.optionId, required this.itemIds});

  final String optionId;
  final List<String> itemIds;

  factory StorefrontBagItemOption.fromJson(Map<String, dynamic> json) =>
      StorefrontBagItemOption(
          optionId: json['optionId'] as String,
          itemIds: _strings(json['itemIds']));

  Map<String, dynamic> toJson() => {'optionId': optionId, 'itemIds': itemIds};
}

/// One line of a bag: a `variantId` (with an optional `productId`), or a
/// `productId` alone.
final class StorefrontBagItem {
  const StorefrontBagItem._(this._variantId, this._productId, this.quantity,
      this.options, this.priceOfferId);

  const StorefrontBagItem.variant(String variantId,
      {required int quantity,
      String? productId,
      List<StorefrontBagItemOption>? options,
      String? priceOfferId})
      : this._(variantId, productId, quantity, options, priceOfferId);

  const StorefrontBagItem.product(String productId,
      {required int quantity,
      List<StorefrontBagItemOption>? options,
      String? priceOfferId})
      : this._(null, productId, quantity, options, priceOfferId);

  final String? _variantId;
  final String? _productId;
  final int quantity;
  final List<StorefrontBagItemOption>? options;

  /// Buy at the price agreed on this offer ([StorefrontPriceOffer.canOrder]).
  /// Needs the shopper token and the offer's own variant, options and quantity.
  /// The line is sold at the agreed price or refused, never at the full price
  /// instead.
  final String? priceOfferId;

  Map<String, dynamic> toJson() => _compact({
        'variantId': _variantId,
        'productId': _productId,
        'quantity': quantity,
        'options': options?.map((o) => o.toJson()).toList(),
        'priceOfferId': priceOfferId,
      });
}

/// Speed of a `DELIVERY` that is not scheduled.
enum StorefrontDeliverySpeed {
  priority('PRIORITY'),
  standard('STANDARD');

  const StorefrontDeliverySpeed(this.wire);
  final String wire;
}

/// How the order reaches the shopper: three shapes, so a date on an immediate
/// delivery or an address on a pickup cannot be written.
sealed class StorefrontDelivery {
  const StorefrontDelivery();

  Map<String, dynamic> toJson();
}

/// `DELIVERY` now: no date and no slot.
final class StorefrontDeliveryNow extends StorefrontDelivery {
  const StorefrontDeliveryNow({this.address, this.speed, this.notes});

  final StorefrontAddressInput? address;
  final StorefrontDeliverySpeed? speed;
  final String? notes;

  @override
  Map<String, dynamic> toJson() => _compact({
        'method': 'DELIVERY',
        'address': address?.toJson(),
        'speed': speed?.wire,
        'notes': notes,
      });
}

/// `DELIVERY` with `speed: SCHEDULED`: needs a [date] and a [slot].
final class StorefrontDeliveryScheduled extends StorefrontDelivery {
  const StorefrontDeliveryScheduled(
      {this.address, required this.date, required this.slot, this.notes});

  final StorefrontAddressInput? address;
  final String date;
  final String slot;
  final String? notes;

  @override
  Map<String, dynamic> toJson() => _compact({
        'method': 'DELIVERY',
        'address': address?.toJson(),
        'speed': 'SCHEDULED',
        'date': date,
        'slot': slot,
        'notes': notes,
      });
}

/// `PICKUP`: only `branchId` and `notes`. Every item must be sold by that
/// branch (`PICKUP_BRANCH_MISMATCH`): use the branch's own ids from
/// `stock.list`.
final class StorefrontPickup extends StorefrontDelivery {
  const StorefrontPickup({this.branchId, this.notes});

  final String? branchId;
  final String? notes;

  @override
  Map<String, dynamic> toJson() =>
      _compact({'method': 'PICKUP', 'branchId': branchId, 'notes': notes});
}

class StorefrontQuoteRequest {
  const StorefrontQuoteRequest(
      {required this.items, this.codes, this.delivery});

  final List<StorefrontBagItem> items;
  final List<String>? codes;
  final StorefrontDelivery? delivery;

  Map<String, dynamic> toJson() => _compact({
        'items': items.map((i) => i.toJson()).toList(),
        'codes': codes,
        'delivery': delivery?.toJson(),
      });
}

class StorefrontLineIssue {
  const StorefrontLineIssue(
      {required this.code,
      required this.message,
      required this.available,
      this.reason});

  /// `INSUFFICIENT_STOCK`, `PRODUCT_UNAVAILABLE`, `STORE_UNAVAILABLE`,
  /// `DELIVERY_BLOCKED`, `PICKUP_UNAVAILABLE`, `INVALID_OPTIONS`,
  /// `PRICE_OFFER_UNAVAILABLE` (open).
  final String code;
  final String message;
  final int? available;

  /// On `PRICE_OFFER_UNAVAILABLE`: `EXPIRED`, `QUANTITY_CHANGED`,
  /// `PRODUCT_CHANGED`, `CURRENCY`, `IN_USE` (open).
  final String? reason;

  factory StorefrontLineIssue.fromJson(Map<String, dynamic> json) =>
      StorefrontLineIssue(
        code: json['code'] as String,
        message: json['message'] as String,
        available: _intOrNull(json['available']),
        reason: json['reason'] as String?,
      );
}

class StorefrontShipmentIssue {
  const StorefrontShipmentIssue({required this.code, required this.message});

  /// Same values as [StorefrontLineIssue.code] (open).
  final String code;
  final String message;

  factory StorefrontShipmentIssue.fromJson(Map<String, dynamic> json) =>
      StorefrontShipmentIssue(
          code: json['code'] as String, message: json['message'] as String);
}

class StorefrontBagLine {
  const StorefrontBagLine({
    required this.item,
    required this.productId,
    required this.variantId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.gross,
    required this.discount,
    required this.net,
    this.priceSource = 'LIST',
    this.priceOfferId,
    required this.giftOfferId,
    required this.issue,
  });

  final int? item;
  final String productId;
  final String? variantId;
  final String name;
  final int quantity;
  final MoneyWire unitPrice;
  final MoneyWire gross;
  final MoneyWire discount;
  final MoneyWire net;

  /// `LIST` (the store's price), `OFFER` (a deal, offer or gift), `PRICE_OFFER`
  /// (an agreed price) (open).
  final String priceSource;

  /// Set only when [priceSource] is `PRICE_OFFER`.
  final String? priceOfferId;
  final String? giftOfferId;
  final StorefrontLineIssue? issue;

  factory StorefrontBagLine.fromJson(Map<String, dynamic> json) =>
      StorefrontBagLine(
        item: _intOrNull(json['item']),
        productId: json['productId'] as String,
        variantId: json['variantId'] as String?,
        name: json['name'] as String,
        quantity: _int(json['quantity']),
        unitPrice:
            MoneyWire.fromJson(json['unitPrice'] as Map<String, dynamic>),
        gross: MoneyWire.fromJson(json['gross'] as Map<String, dynamic>),
        discount: MoneyWire.fromJson(json['discount'] as Map<String, dynamic>),
        net: MoneyWire.fromJson(json['net'] as Map<String, dynamic>),
        priceSource: json['priceSource'] as String,
        priceOfferId: json['priceOfferId'] as String?,
        giftOfferId: json['giftOfferId'] as String?,
        issue: castData(json['issue'], StorefrontLineIssue.fromJson),
      );
}

class StorefrontPickupPlace {
  const StorefrontPickupPlace({
    required this.addressLine1,
    required this.area,
    required this.landmark,
    required this.countryCode,
    required this.lat,
    required this.lon,
  });

  final String addressLine1;
  final String? area;
  final String? landmark;
  final String? countryCode;
  final double? lat;
  final double? lon;

  factory StorefrontPickupPlace.fromJson(Map<String, dynamic> json) =>
      StorefrontPickupPlace(
        addressLine1: json['addressLine1'] as String,
        area: json['area'] as String?,
        landmark: json['landmark'] as String?,
        countryCode: json['countryCode'] as String?,
        lat: _doubleOrNull(json['lat']),
        lon: _doubleOrNull(json['lon']),
      );
}

class StorefrontShipmentOpening {
  const StorefrontShipmentOpening(
      {required this.isOpenNow,
      required this.opensAt,
      required this.opensLabel,
      this.closedUntil,
      this.closedUntilLabel});

  final bool? isOpenNow;
  final String? opensAt;
  final String? opensLabel;

  /// During a planned holiday, when the seller is back. It takes no orders
  /// until then.
  final String? closedUntil;

  /// The same in the seller's time, ready to show.
  final String? closedUntilLabel;

  factory StorefrontShipmentOpening.fromJson(Map<String, dynamic> json) =>
      StorefrontShipmentOpening(
        isOpenNow: json['isOpenNow'] as bool?,
        opensAt: json['opensAt'] as String?,
        opensLabel: json['opensLabel'] as String?,
        closedUntil: json['closedUntil'] as String?,
        closedUntilLabel: json['closedUntilLabel'] as String?,
      );
}

class StorefrontShipmentPickup {
  const StorefrontShipmentPickup(
      {required this.available, required this.location});

  final bool available;
  final StorefrontPickupPlace? location;

  factory StorefrontShipmentPickup.fromJson(Map<String, dynamic> json) =>
      StorefrontShipmentPickup(
        available: json['available'] as bool,
        location: castData(json['location'], StorefrontPickupPlace.fromJson),
      );
}

class StorefrontShipmentPayOnDelivery {
  const StorefrontShipmentPayOnDelivery(
      {required this.available, required this.reason, required this.collect});

  final bool available;

  /// `STORE_OFF`, `PICKUP`, `OVER_LIMIT`, `UNDER_MINIMUM`, `BUYER_BLOCKED`,
  /// `NOTHING_TO_COLLECT`, `PHONE_REQUIRED`, `UNAVAILABLE` (open).
  final String? reason;
  final MoneyWire? collect;

  factory StorefrontShipmentPayOnDelivery.fromJson(Map<String, dynamic> json) =>
      StorefrontShipmentPayOnDelivery(
        available: json['available'] as bool,
        reason: json['reason'] as String?,
        collect: _money(json['collect']),
      );
}

class StorefrontShipment {
  const StorefrontShipment({
    required this.branchId,
    required this.name,
    required this.method,
    required this.status,
    required this.fee,
    required this.feeBeforeDiscount,
    required this.serviceFee,
    required this.total,
    required this.distanceKm,
    required this.etaSeconds,
    required this.opening,
    required this.pickup,
    required this.payOnDelivery,
    required this.issues,
    required this.lines,
  });

  final String branchId;
  final String name;

  /// `DELIVERY`, `PICKUP` (open).
  final String method;

  /// `PRICED`, `NEEDS_ADDRESS`, `BLOCKED` (open).
  final String status;
  final MoneyWire fee;
  final MoneyWire feeBeforeDiscount;
  final MoneyWire serviceFee;
  final MoneyWire total;
  final double? distanceKm;
  final int? etaSeconds;
  final StorefrontShipmentOpening opening;
  final StorefrontShipmentPickup pickup;
  final StorefrontShipmentPayOnDelivery payOnDelivery;
  final List<StorefrontShipmentIssue> issues;
  final List<StorefrontBagLine> lines;

  factory StorefrontShipment.fromJson(Map<String, dynamic> json) =>
      StorefrontShipment(
        branchId: json['branchId'] as String,
        name: json['name'] as String,
        method: json['method'] as String,
        status: json['status'] as String,
        fee: MoneyWire.fromJson(json['fee'] as Map<String, dynamic>),
        feeBeforeDiscount: MoneyWire.fromJson(
            json['feeBeforeDiscount'] as Map<String, dynamic>),
        serviceFee:
            MoneyWire.fromJson(json['serviceFee'] as Map<String, dynamic>),
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        distanceKm: _doubleOrNull(json['distanceKm']),
        etaSeconds: _intOrNull(json['etaSeconds']),
        opening: StorefrontShipmentOpening.fromJson(
            json['opening'] as Map<String, dynamic>),
        pickup: StorefrontShipmentPickup.fromJson(
            json['pickup'] as Map<String, dynamic>),
        payOnDelivery: StorefrontShipmentPayOnDelivery.fromJson(
            json['payOnDelivery'] as Map<String, dynamic>),
        issues: _list(json['issues'], StorefrontShipmentIssue.fromJson),
        lines: _list(json['lines'], StorefrontBagLine.fromJson),
      );
}

class StorefrontAppliedOffer {
  const StorefrontAppliedOffer({
    required this.id,
    required this.name,
    required this.code,
    required this.mechanic,
    required this.saving,
    String? kind,
  }) : kind = kind ?? mechanic;

  final String? id;
  final String? name;
  final String? code;

  /// How it works (open), as [StorefrontOffer.kind].
  final String kind;

  /// The same as [kind], under its first name.
  final String mechanic;
  final MoneyWire saving;

  factory StorefrontAppliedOffer.fromJson(Map<String, dynamic> json) =>
      StorefrontAppliedOffer(
        id: json['id'] as String?,
        name: json['name'] as String?,
        code: json['code'] as String?,
        mechanic: json['mechanic'] as String,
        kind: json['kind'] as String?,
        saving: MoneyWire.fromJson(json['saving'] as Map<String, dynamic>),
      );
}

class StorefrontRefusedCode {
  const StorefrontRefusedCode(
      {required this.code, required this.reasonCode, required this.reason});

  final String code;

  /// `UNKNOWN_CODE`, `NOT_FOR_THESE_STORES`, `NOT_FOR_THESE_ITEMS`,
  /// `NOT_ELIGIBLE`, `MISCONFIGURED`, `ONE_PLATFORM_CODE`,
  /// `ONE_STORE_CODE_PER_STORE`, `USED_UP`, `OWN_STORE`, `STORE_FUNDED_ONLY`,
  /// `NOT_APPLIED` (open).
  final String reasonCode;
  final String reason;

  factory StorefrontRefusedCode.fromJson(Map<String, dynamic> json) =>
      StorefrontRefusedCode(
        code: json['code'] as String,
        reasonCode: json['reasonCode'] as String,
        reason: json['reason'] as String,
      );
}

class StorefrontOfferProgress {
  const StorefrontOfferProgress({
    required this.offerId,
    required this.mechanic,
    required this.text,
    required this.moreUnits,
    required this.moreAmount,
    required this.progressBps,
    String? kind,
  }) : kind = kind ?? mechanic;

  final String offerId;

  /// How it works (open), as [StorefrontOffer.kind].
  final String kind;

  /// The same as [kind], under its first name.
  final String mechanic;
  final String text;
  final int? moreUnits;
  final MoneyWire? moreAmount;
  final int progressBps;

  factory StorefrontOfferProgress.fromJson(Map<String, dynamic> json) =>
      StorefrontOfferProgress(
        offerId: json['offerId'] as String,
        mechanic: json['mechanic'] as String,
        kind: json['kind'] as String?,
        text: json['text'] as String,
        moreUnits: _intOrNull(json['moreUnits']),
        moreAmount: _money(json['moreAmount']),
        progressBps: _int(json['progressBps']),
      );
}

class StorefrontDeliveryChoice {
  const StorefrontDeliveryChoice({
    required this.speed,
    required this.available,
    required this.needs,
    required this.fee,
    required this.total,
  });

  /// `PRIORITY`, `STANDARD`, `SCHEDULED` (open).
  final String speed;
  final bool available;

  /// What the choice still needs: `date`, `slot` (open).
  final List<String> needs;
  final MoneyWire? fee;
  final MoneyWire? total;

  factory StorefrontDeliveryChoice.fromJson(Map<String, dynamic> json) =>
      StorefrontDeliveryChoice(
        speed: json['speed'] as String,
        available: json['available'] as bool,
        needs: _strings(json['needs']),
        fee: _money(json['fee']),
        total: _money(json['total']),
      );
}

class StorefrontTotals {
  const StorefrontTotals({
    required this.items,
    required this.discount,
    required this.delivery,
    required this.serviceFee,
    required this.total,
    required this.dueNow,
    required this.dueOnDelivery,
  });

  final MoneyWire items;
  final MoneyWire discount;
  final MoneyWire delivery;
  final MoneyWire serviceFee;
  final MoneyWire total;
  final MoneyWire dueNow;
  final MoneyWire dueOnDelivery;

  factory StorefrontTotals.fromJson(Map<String, dynamic> json) =>
      StorefrontTotals(
        items: MoneyWire.fromJson(json['items'] as Map<String, dynamic>),
        discount: MoneyWire.fromJson(json['discount'] as Map<String, dynamic>),
        delivery: MoneyWire.fromJson(json['delivery'] as Map<String, dynamic>),
        serviceFee:
            MoneyWire.fromJson(json['serviceFee'] as Map<String, dynamic>),
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        dueNow: MoneyWire.fromJson(json['dueNow'] as Map<String, dynamic>),
        dueOnDelivery:
            MoneyWire.fromJson(json['dueOnDelivery'] as Map<String, dynamic>),
      );
}

class StorefrontBagQuote {
  const StorefrontBagQuote({
    required this.currency,
    required this.orderable,
    required this.shipments,
    required this.offers,
    required this.refusedCodes,
    required this.progress,
    required this.deliveryChoices,
    required this.totals,
    required this.expectedTotalMinor,
  });

  final String currency;
  final bool orderable;
  final List<StorefrontShipment> shipments;
  final List<StorefrontAppliedOffer> offers;
  final List<StorefrontRefusedCode> refusedCodes;
  final List<StorefrontOfferProgress> progress;
  final List<StorefrontDeliveryChoice> deliveryChoices;
  final StorefrontTotals totals;

  /// Send this back as `expectedTotalMinor` when you create the order.
  final String expectedTotalMinor;

  factory StorefrontBagQuote.fromJson(Map<String, dynamic> json) =>
      StorefrontBagQuote(
        currency: json['currency'] as String,
        orderable: json['orderable'] as bool,
        shipments: _list(json['shipments'], StorefrontShipment.fromJson),
        offers: _list(json['offers'], StorefrontAppliedOffer.fromJson),
        refusedCodes:
            _list(json['refusedCodes'], StorefrontRefusedCode.fromJson),
        progress: _list(json['progress'], StorefrontOfferProgress.fromJson),
        deliveryChoices:
            _list(json['deliveryChoices'], StorefrontDeliveryChoice.fromJson),
        totals:
            StorefrontTotals.fromJson(json['totals'] as Map<String, dynamic>),
        expectedTotalMinor: json['expectedTotalMinor'] as String,
      );
}

// ---------------------------------------------------------------- shoppers

/// Exactly one of a phone (with its country code) and an email.
sealed class StorefrontContact {
  const StorefrontContact();

  Map<String, dynamic> toJson();
}

final class StorefrontPhone extends StorefrontContact {
  const StorefrontPhone(this.phone);

  final String phone;

  @override
  Map<String, dynamic> toJson() => {'phone': phone};
}

final class StorefrontEmail extends StorefrontContact {
  const StorefrontEmail(this.email);

  final String email;

  @override
  Map<String, dynamic> toJson() => {'email': email};
}

/// `POST .../shoppers/login-code`.
class StorefrontLoginCodeRequest {
  const StorefrontLoginCodeRequest({required this.contact, this.shopperIp});

  final StorefrontContact contact;

  /// The shopper's IP, for rate limits.
  final String? shopperIp;

  Map<String, dynamic> toJson() =>
      _compact({...contact.toJson(), 'shopperIp': shopperIp});
}

class StorefrontLoginCodeSent {
  const StorefrontLoginCodeSent(
      {required this.loginId,
      required this.channel,
      required this.expiresInSeconds});

  final String loginId;

  /// `sms`, `email` (open).
  final String channel;
  final int expiresInSeconds;

  factory StorefrontLoginCodeSent.fromJson(Map<String, dynamic> json) =>
      StorefrontLoginCodeSent(
        loginId: json['loginId'] as String,
        channel: json['channel'] as String,
        expiresInSeconds: _int(json['expiresInSeconds']),
      );
}

/// `POST .../shoppers/verify`: the same contact, the `loginId` and the 6-digit
/// code. On staging the code is always `000000`.
class StorefrontVerifyRequest {
  const StorefrontVerifyRequest(
      {required this.contact, required this.loginId, required this.code});

  final StorefrontContact contact;
  final String loginId;
  final String code;

  Map<String, dynamic> toJson() =>
      {...contact.toJson(), 'loginId': loginId, 'code': code};
}

class StorefrontShopperSession {
  const StorefrontShopperSession(
      {required this.shopperToken,
      required this.expiresAt,
      required this.canOrder,
      this.sessionEndsAt});

  /// Keep it on your server and pass it per call. It works with this API key
  /// and this store only, and never changes. [toString] masks it.
  final String shopperToken;

  /// When the token ends if it is not used again: 30 minutes after its last
  /// use. Every call with it moves this, never past [sessionEndsAt].
  final String expiresAt;

  /// When it ends however much it is used: 2 hours after sign-in.
  final String? sessionEndsAt;

  /// False for an email sign-in, which can read orders but not order or book a
  /// return.
  final bool canOrder;

  factory StorefrontShopperSession.fromJson(Map<String, dynamic> json) =>
      StorefrontShopperSession(
        shopperToken: json['shopperToken'] as String,
        expiresAt: json['expiresAt'] as String,
        sessionEndsAt: json['sessionEndsAt'] as String?,
        canOrder: json['canOrder'] as bool,
      );

  @override
  String toString() =>
      'StorefrontShopperSession(shopperToken: ***, expiresAt: $expiresAt, canOrder: $canOrder)';
}

class StorefrontOrderSummary {
  const StorefrontOrderSummary({
    required this.orderId,
    required this.orderNumber,
    required this.branchId,
    required this.branchName,
    required this.status,
    required this.method,
    required this.placedAt,
    required this.total,
    required this.payment,
    this.checkoutId,
    this.paymentReference,
  });

  final String orderId;
  final String orderNumber;
  final String branchId;
  final String? branchName;

  /// `PENDING_PAYMENT`, `PENDING`, `CONFIRMED`, `PROCESSING`, `COMPLETED`,
  /// `DECLINED`, `CANCELLED` (open).
  final String status;

  /// `DELIVERY`, `PICKUP` (open).
  final String method;
  final String placedAt;
  final MoneyWire total;

  /// `PENDING`, `PAID`, `PAY_ON_DELIVERY`, `NOT_PAID`, `REFUNDING`, `REFUNDED` (open).
  final String payment;

  /// Orders paid together share it, and the webhooks carry it. Null on an old
  /// order.
  final String? checkoutId;

  /// The `ref` your return page gets. Orders paid together share it. Null on an
  /// old order.
  final String? paymentReference;

  factory StorefrontOrderSummary.fromJson(Map<String, dynamic> json) =>
      StorefrontOrderSummary(
        orderId: json['orderId'] as String,
        orderNumber: json['orderNumber'] as String,
        branchId: json['branchId'] as String,
        branchName: json['branchName'] as String?,
        status: json['status'] as String,
        method: json['method'] as String,
        placedAt: json['placedAt'] as String,
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        payment: json['payment'] as String,
        checkoutId: json['checkoutId'] as String?,
        paymentReference: json['paymentReference'] as String?,
      );
}

/// One order of `orders.list`: a summary and when it last changed.
class StorefrontOrderListItem extends StorefrontOrderSummary {
  const StorefrontOrderListItem({
    required super.orderId,
    required super.orderNumber,
    required super.branchId,
    required super.branchName,
    required super.status,
    required super.method,
    required super.placedAt,
    required super.total,
    required super.payment,
    super.checkoutId,
    super.paymentReference,
    required this.updatedAt,
  });

  /// The last change to the order, its delivery or its refund: what
  /// `updatedSince` asks.
  final String updatedAt;

  factory StorefrontOrderListItem.fromJson(Map<String, dynamic> json) {
    final order = StorefrontOrderSummary.fromJson(json);
    return StorefrontOrderListItem(
      orderId: order.orderId,
      orderNumber: order.orderNumber,
      branchId: order.branchId,
      branchName: order.branchName,
      status: order.status,
      method: order.method,
      placedAt: order.placedAt,
      total: order.total,
      payment: order.payment,
      checkoutId: order.checkoutId,
      paymentReference: order.paymentReference,
      updatedAt: json['updatedAt'] as String,
    );
  }
}

class StorefrontShopper {
  const StorefrontShopper({
    required this.name,
    required this.phone,
    required this.email,
    required this.canOrder,
    required this.orders,
    this.expiresAt,
    this.sessionEndsAt,
  });

  final String? name;
  final String? phone;
  final String? email;
  final bool canOrder;

  /// When the shopper token ends if it is not used again, as this call left it.
  final String? expiresAt;

  /// When it ends however much it is used: 2 hours after sign-in.
  final String? sessionEndsAt;
  final StorefrontPage<StorefrontOrderSummary> orders;

  factory StorefrontShopper.fromJson(Map<String, dynamic> json) =>
      StorefrontShopper(
        name: json['name'] as String?,
        phone: json['phone'] as String?,
        email: json['email'] as String?,
        canOrder: json['canOrder'] as bool,
        orders: StorefrontPage.fromJson(json['orders'] as Map<String, dynamic>,
            StorefrontOrderSummary.fromJson),
        expiresAt: json['expiresAt'] as String?,
        sessionEndsAt: json['sessionEndsAt'] as String?,
      );
}

// ---------------------------------------------------------------- orders

/// `POST .../orders`. [expectedTotalMinor] is the quote's total: a total that
/// changed since is 409 `TOTAL_CHANGED` (`details.total` is the new one).
class StorefrontCreateOrderRequest {
  const StorefrontCreateOrderRequest({
    required this.items,
    this.codes,
    required this.delivery,
    required this.expectedTotalMinor,
    required this.currency,
    this.payOnDelivery,
    required this.returnUrl,
    required this.cancelUrl,
  });

  final List<StorefrontBagItem> items;
  final List<String>? codes;
  final StorefrontDelivery delivery;
  final String expectedTotalMinor;
  final String currency;
  final bool? payOnDelivery;
  final String returnUrl;
  final String cancelUrl;

  Map<String, dynamic> toJson() => _compact({
        'items': items.map((i) => i.toJson()).toList(),
        'codes': codes,
        'delivery': delivery.toJson(),
        'expectedTotalMinor': expectedTotalMinor,
        'currency': currency,
        'payOnDelivery': payOnDelivery,
        'returnUrl': returnUrl,
        'cancelUrl': cancelUrl,
      });
}

class StorefrontPlacedOrder {
  const StorefrontPlacedOrder({
    required this.orderId,
    required this.orderNumber,
    required this.branchId,
    required this.status,
    required this.total,
  });

  final String orderId;
  final String orderNumber;
  final String branchId;
  final String status;
  final MoneyWire total;

  factory StorefrontPlacedOrder.fromJson(Map<String, dynamic> json) =>
      StorefrontPlacedOrder(
        orderId: json['orderId'] as String,
        orderNumber: json['orderNumber'] as String,
        branchId: json['branchId'] as String,
        status: json['status'] as String,
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
      );
}

class StorefrontOrderPlaced {
  const StorefrontOrderPlaced({
    required this.orders,
    required this.total,
    required this.dueNow,
    required this.dueOnDelivery,
    required this.paymentUrl,
    required this.cancelUrlUsed,
    required this.payBefore,
    this.checkoutId,
    this.paymentReference,
  });

  final List<StorefrontPlacedOrder> orders;

  /// The payment these orders share. Orders and webhooks carry it too.
  final String? checkoutId;

  /// The `ref` your return page gets (`returnUrl?ref=<paymentReference>`). Save
  /// it to match the shopper who comes back. Coming back is not proof of
  /// payment: read the order.
  final String? paymentReference;
  final MoneyWire total;
  final MoneyWire dueNow;
  final MoneyWire dueOnDelivery;

  /// Send the shopper here to pay; null when nothing is due now.
  final String? paymentUrl;
  final bool? cancelUrlUsed;
  final String? payBefore;

  factory StorefrontOrderPlaced.fromJson(Map<String, dynamic> json) =>
      StorefrontOrderPlaced(
        orders: _list(json['orders'], StorefrontPlacedOrder.fromJson),
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        dueNow: MoneyWire.fromJson(json['dueNow'] as Map<String, dynamic>),
        dueOnDelivery:
            MoneyWire.fromJson(json['dueOnDelivery'] as Map<String, dynamic>),
        paymentUrl: json['paymentUrl'] as String?,
        cancelUrlUsed: json['cancelUrlUsed'] as bool?,
        payBefore: json['payBefore'] as String?,
        checkoutId: json['checkoutId'] as String?,
        paymentReference: json['paymentReference'] as String?,
      );
}

class StorefrontOrderItem {
  const StorefrontOrderItem({
    required this.orderItemId,
    required this.productId,
    required this.variantId,
    required this.name,
    required this.quantity,
    required this.gift,
    required this.total,
    this.priceSource = 'LIST',
    this.priceOfferId,
  });

  final String orderItemId;
  final String? productId;
  final String? variantId;
  final String name;
  final int quantity;
  final bool gift;

  /// As [StorefrontBagLine.priceSource].
  final String priceSource;
  final String? priceOfferId;
  final MoneyWire? total;

  factory StorefrontOrderItem.fromJson(Map<String, dynamic> json) =>
      StorefrontOrderItem(
        orderItemId: json['orderItemId'] as String,
        productId: json['productId'] as String?,
        variantId: json['variantId'] as String?,
        name: json['name'] as String,
        quantity: _int(json['quantity']),
        gift: json['gift'] as bool,
        total: _money(json['total']),
        priceSource: json['priceSource'] as String,
        priceOfferId: json['priceOfferId'] as String?,
      );
}

class StorefrontOrderTotals {
  const StorefrontOrderTotals(
      {required this.total, required this.dueOnDelivery});

  final MoneyWire total;
  final MoneyWire dueOnDelivery;

  factory StorefrontOrderTotals.fromJson(Map<String, dynamic> json) =>
      StorefrontOrderTotals(
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        dueOnDelivery:
            MoneyWire.fromJson(json['dueOnDelivery'] as Map<String, dynamic>),
      );
}

class StorefrontProofOfDelivery {
  const StorefrontProofOfDelivery(
      {required this.step, required this.completedAt});

  /// `NOT_YET`, `CODE_NEEDED`, `DONE`, `NOT_NEEDED` (open).
  final String step;
  final String? completedAt;

  factory StorefrontProofOfDelivery.fromJson(Map<String, dynamic> json) =>
      StorefrontProofOfDelivery(
        step: json['step'] as String,
        completedAt: json['completedAt'] as String?,
      );
}

class StorefrontOrderPickup {
  const StorefrontOrderPickup({
    required this.location,
    required this.readyAt,
    required this.collectBy,
    required this.expired,
  });

  final StorefrontPickupPlace? location;
  final String? readyAt;
  final String? collectBy;
  final bool expired;

  factory StorefrontOrderPickup.fromJson(Map<String, dynamic> json) =>
      StorefrontOrderPickup(
        location: castData(json['location'], StorefrontPickupPlace.fromJson),
        readyAt: json['readyAt'] as String?,
        collectBy: json['collectBy'] as String?,
        expired: json['expired'] as bool,
      );
}

/// An order (`GET .../orders/{orderId}`).
class StorefrontOrder {
  const StorefrontOrder({
    required this.summary,
    required this.preparation,
    required this.deliveryStatus,
    required this.items,
    required this.totals,
    required this.paymentUrl,
    required this.payBefore,
    required this.trackingUrl,
    required this.proofOfDelivery,
    required this.pickup,
  });

  /// `orderId`, `orderNumber`, `branchId`, `branchName`, `status`, `method`,
  /// `placedAt`, `total`, `payment`, `checkoutId` and `paymentReference`.
  final StorefrontOrderSummary summary;

  /// `PREPARING`, `READY_FOR_PICKUP` (open).
  final String? preparation;

  /// The delivery's status, one of the [DeliveryStatus] values (open).
  final String? deliveryStatus;
  final List<StorefrontOrderItem> items;
  final StorefrontOrderTotals totals;
  final String? paymentUrl;
  final String? payBefore;
  final String? trackingUrl;
  final StorefrontProofOfDelivery proofOfDelivery;
  final StorefrontOrderPickup? pickup;

  factory StorefrontOrder.fromJson(Map<String, dynamic> json) =>
      StorefrontOrder(
        summary: StorefrontOrderSummary.fromJson(json),
        preparation: json['preparation'] as String?,
        deliveryStatus: json['deliveryStatus'] as String?,
        items: _list(json['items'], StorefrontOrderItem.fromJson),
        totals: StorefrontOrderTotals.fromJson(
            json['totals'] as Map<String, dynamic>),
        paymentUrl: json['paymentUrl'] as String?,
        payBefore: json['payBefore'] as String?,
        trackingUrl: json['trackingUrl'] as String?,
        proofOfDelivery: StorefrontProofOfDelivery.fromJson(
            json['proofOfDelivery'] as Map<String, dynamic>),
        pickup: castData(json['pickup'], StorefrontOrderPickup.fromJson),
      );
}

// ---------------------------------------------------------------- returns

/// Why the shopper returns an item (request enum: closed).
enum StorefrontReturnReason {
  wrongItem('WRONG_ITEM'),
  damaged('DAMAGED'),
  notAsDescribed('NOT_AS_DESCRIBED'),
  changedMind('CHANGED_MIND'),
  other('OTHER');

  const StorefrontReturnReason(this.wire);
  final String wire;
}

class StorefrontReturnItem {
  const StorefrontReturnItem({
    required this.orderItemId,
    required this.productId,
    required this.name,
    required this.quantity,
  });

  final String orderItemId;
  final String? productId;
  final String name;
  final int quantity;

  factory StorefrontReturnItem.fromJson(Map<String, dynamic> json) =>
      StorefrontReturnItem(
        orderItemId: json['orderItemId'] as String,
        productId: json['productId'] as String?,
        name: json['name'] as String,
        quantity: _int(json['quantity']),
      );
}

class StorefrontReturnFee {
  const StorefrontReturnFee(
      {required this.total,
      required this.storePays,
      required this.shopperPays});

  final MoneyWire total;
  final MoneyWire storePays;
  final MoneyWire shopperPays;

  factory StorefrontReturnFee.fromJson(Map<String, dynamic> json) =>
      StorefrontReturnFee(
        total: MoneyWire.fromJson(json['total'] as Map<String, dynamic>),
        storePays:
            MoneyWire.fromJson(json['storePays'] as Map<String, dynamic>),
        shopperPays:
            MoneyWire.fromJson(json['shopperPays'] as Map<String, dynamic>),
      );
}

class StorefrontReturnReasonDetail {
  const StorefrontReturnReasonDetail(
      {required this.reason, required this.note, required this.storeFault});

  /// A [StorefrontReturnReason] wire value (open).
  final String reason;
  final String? note;
  final bool storeFault;

  factory StorefrontReturnReasonDetail.fromJson(Map<String, dynamic> json) =>
      StorefrontReturnReasonDetail(
        reason: json['reason'] as String,
        note: json['note'] as String?,
        storeFault: json['storeFault'] as bool,
      );
}

class StorefrontRefundAmounts {
  const StorefrontRefundAmounts({
    required this.items,
    required this.cover,
    required this.deducted,
    required this.buyer,
    required this.store,
  });

  final MoneyWire items;
  final MoneyWire cover;
  final MoneyWire deducted;
  final MoneyWire buyer;
  final MoneyWire store;

  factory StorefrontRefundAmounts.fromJson(Map<String, dynamic> json) =>
      StorefrontRefundAmounts(
        items: MoneyWire.fromJson(json['items'] as Map<String, dynamic>),
        cover: MoneyWire.fromJson(json['cover'] as Map<String, dynamic>),
        deducted: MoneyWire.fromJson(json['deducted'] as Map<String, dynamic>),
        buyer: MoneyWire.fromJson(json['buyer'] as Map<String, dynamic>),
        store: MoneyWire.fromJson(json['store'] as Map<String, dynamic>),
      );
}

class StorefrontRefund {
  const StorefrontRefund({
    required this.status,
    required this.receivedAt,
    required this.storeDecideBy,
    required this.storeConfirmedAt,
    required this.amounts,
    required this.settledAt,
  });

  /// `AWAITING_STORE`, `DISPUTED`, `DUE` (on its way), `REFUNDED`, `DECLINED`
  /// (no refund), `NEEDS_SUPPORT` (Waysdrop support is finishing it by hand, so
  /// it is not a "no") (open).
  final String status;
  final String receivedAt;
  final String storeDecideBy;
  final String? storeConfirmedAt;
  final StorefrontRefundAmounts? amounts;
  final String? settledAt;

  factory StorefrontRefund.fromJson(Map<String, dynamic> json) =>
      StorefrontRefund(
        status: json['status'] as String,
        receivedAt: json['receivedAt'] as String,
        storeDecideBy: json['storeDecideBy'] as String,
        storeConfirmedAt: json['storeConfirmedAt'] as String?,
        amounts: castData(json['amounts'], StorefrontRefundAmounts.fromJson),
        settledAt: json['settledAt'] as String?,
      );
}

class StorefrontActiveReturn {
  const StorefrontActiveReturn({
    required this.status,
    required this.fee,
    required this.returnReason,
    required this.refund,
  });

  /// `REQUEST_CREATED` .. `RETURNED`, `CANCELLED` (open).
  final String status;
  final StorefrontReturnFee fee;
  final StorefrontReturnReasonDetail? returnReason;
  final StorefrontRefund? refund;

  factory StorefrontActiveReturn.fromJson(Map<String, dynamic> json) =>
      StorefrontActiveReturn(
        status: json['status'] as String,
        fee: StorefrontReturnFee.fromJson(json['fee'] as Map<String, dynamic>),
        returnReason: castData(
            json['returnReason'], StorefrontReturnReasonDetail.fromJson),
        refund: castData(json['refund'], StorefrontRefund.fromJson),
      );
}

class StorefrontReturn {
  const StorefrontReturn({
    required this.orderId,
    required this.eligible,
    required this.reason,
    required this.returnBy,
    required this.items,
    required this.reasons,
    required this.activeReturn,
  });

  final String orderId;
  final bool eligible;

  /// `NO_RETURN_POLICY`, `RETURNS_NOT_ACCEPTED`, `NOT_DELIVERED`,
  /// `WINDOW_CLOSED`, `RETURN_EXISTS`, `NOT_SUPPORTED`, `NEEDS_SUPPORT` (open).
  final String? reason;
  final String? returnBy;
  final List<StorefrontReturnItem> items;

  /// The reasons the store accepts: [StorefrontReturnReason] wire values (open).
  final List<String> reasons;
  final StorefrontActiveReturn? activeReturn;

  factory StorefrontReturn.fromJson(Map<String, dynamic> json) =>
      StorefrontReturn(
        orderId: json['orderId'] as String,
        eligible: json['eligible'] as bool,
        reason: json['reason'] as String?,
        returnBy: json['returnBy'] as String?,
        items: _list(json['items'], StorefrontReturnItem.fromJson),
        reasons: _strings(json['reasons']),
        activeReturn:
            castData(json['activeReturn'], StorefrontActiveReturn.fromJson),
      );
}

class StorefrontReturnQuoteItem {
  const StorefrontReturnQuoteItem(
      {required this.orderItemId, required this.quantity});

  final String orderItemId;
  final int quantity;

  Map<String, dynamic> toJson() =>
      {'orderItemId': orderItemId, 'quantity': quantity};
}

class StorefrontReturnQuoteRequest {
  const StorefrontReturnQuoteRequest(
      {required this.items, required this.reason, this.note});

  final List<StorefrontReturnQuoteItem> items;
  final StorefrontReturnReason reason;
  final String? note;

  Map<String, dynamic> toJson() => _compact({
        'items': items.map((i) => i.toJson()).toList(),
        'reason': reason.wire,
        'note': note,
      });
}

class StorefrontReturnQuote {
  const StorefrontReturnQuote({
    required this.quoteId,
    required this.expiresAt,
    required this.fee,
    required this.bookable,
  });

  final String quoteId;
  final String expiresAt;
  final StorefrontReturnFee fee;
  final bool bookable;

  factory StorefrontReturnQuote.fromJson(Map<String, dynamic> json) =>
      StorefrontReturnQuote(
        quoteId: json['quoteId'] as String,
        expiresAt: json['expiresAt'] as String,
        fee: StorefrontReturnFee.fromJson(json['fee'] as Map<String, dynamic>),
        bookable: json['bookable'] as bool,
      );
}

class StorefrontReturnBookRequest {
  const StorefrontReturnBookRequest(
      {required this.quoteId, required this.reason});

  final String quoteId;
  final StorefrontReturnReason reason;

  Map<String, dynamic> toJson() => {'quoteId': quoteId, 'reason': reason.wire};
}

// ---------------------------------------------------------------- list params

/// Query of `GET .../products`. [tags] repeat as `tag=key=value`, [ids] are
/// comma-joined (left out when empty), [updatedSince] is sent as ISO 8601 UTC
/// with a `Z`.
class ListStorefrontProductsParams {
  const ListStorefrontProductsParams({
    this.limit,
    this.cursor,
    this.q,
    this.category,
    this.tags = const [],
    this.ids = const [],
    this.updatedSince,
    this.currency,
  });

  final int? limit;
  final String? cursor;
  final String? q;
  final String? category;
  final List<StorefrontAttribute> tags;
  final List<String> ids;
  final DateTime? updatedSince;
  final String? currency;
}

// ---------------------------------------------------------------- price offers

/// How long each side has to answer, and how long an agreed price is held.
class StorefrontPriceOfferWindows {
  const StorefrontPriceOfferWindows({
    required this.storeReplyHours,
    required this.customerReplyHours,
    required this.holdHours,
  });

  final int storeReplyHours;
  final int customerReplyHours;
  final int holdHours;

  factory StorefrontPriceOfferWindows.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferWindows(
        storeReplyHours: _int(json['storeReplyHours']),
        customerReplyHours: _int(json['customerReplyHours']),
        holdHours: _int(json['holdHours']),
      );
}

/// Offers left today on a product; [from] is when the next opens, with none
/// left.
class StorefrontPriceOfferTriesLeft {
  const StorefrontPriceOfferTriesLeft({
    required this.left,
    required this.max,
    required this.from,
  });

  final int left;
  final int max;
  final String? from;

  factory StorefrontPriceOfferTriesLeft.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferTriesLeft(
        left: _int(json['left']),
        max: _int(json['max']),
        from: json['from'] as String?,
      );
}

/// The prices a shopper may offer for an item.
class StorefrontPriceOfferBounds {
  const StorefrontPriceOfferBounds({
    required this.productId,
    required this.variantId,
    required this.quantity,
    required this.listUnitPrice,
    required this.minUnitPrice,
    required this.maxUnitPrice,
    required this.step,
    required this.triesLeft,
    required this.windows,
  });

  final String productId;
  final String? variantId;
  final int quantity;
  final MoneyWire listUnitPrice;

  /// Waysdrop's rule for every store, never the store's own lowest price.
  final MoneyWire minUnitPrice;
  final MoneyWire maxUnitPrice;
  final MoneyWire step;
  final StorefrontPriceOfferTriesLeft triesLeft;
  final StorefrontPriceOfferWindows windows;

  factory StorefrontPriceOfferBounds.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferBounds(
        productId: json['productId'] as String,
        variantId: json['variantId'] as String?,
        quantity: _int(json['quantity']),
        listUnitPrice:
            MoneyWire.fromJson(json['listUnitPrice'] as Map<String, dynamic>),
        minUnitPrice:
            MoneyWire.fromJson(json['minUnitPrice'] as Map<String, dynamic>),
        maxUnitPrice:
            MoneyWire.fromJson(json['maxUnitPrice'] as Map<String, dynamic>),
        step: MoneyWire.fromJson(json['step'] as Map<String, dynamic>),
        triesLeft: StorefrontPriceOfferTriesLeft.fromJson(
            json['triesLeft'] as Map<String, dynamic>),
        windows: StorefrontPriceOfferWindows.fromJson(
            json['windows'] as Map<String, dynamic>),
      );
}

/// What an offer is for: a variant, or a product without variants.
final class StorefrontPriceOfferItem {
  const StorefrontPriceOfferItem.variant(String variantId,
      {required this.quantity, String? productId})
      : _variantId = variantId,
        _productId = productId;

  const StorefrontPriceOfferItem.product(String productId,
      {required this.quantity})
      : _variantId = null,
        _productId = productId;

  final String? _variantId;
  final String? _productId;
  final int quantity;

  Map<String, dynamic> toJson() => _compact({
        'variantId': _variantId,
        'productId': _productId,
        'quantity': quantity,
      });
}

class StorefrontMakePriceOfferRequest {
  const StorefrontMakePriceOfferRequest(
      {required this.item, required this.unitPriceMinor, this.options});

  final StorefrontPriceOfferItem item;

  /// The price for ONE, in minor units of the listed price's currency.
  final String unitPriceMinor;
  final List<StorefrontBagItemOption>? options;

  Map<String, dynamic> toJson() => {
        ...item.toJson(),
        'unitPriceMinor': unitPriceMinor,
        if (options != null)
          'options': options!.map((o) => o.toJson()).toList(),
      };
}

enum StorefrontPriceOfferDeclineReason {
  priceTooHigh('PRICE_TOO_HIGH'),
  other('OTHER');

  const StorefrontPriceOfferDeclineReason(this.wire);
  final String wire;
}

/// The lowest and highest price for one the shopper can answer with.
class StorefrontPriceOfferRange {
  const StorefrontPriceOfferRange({
    required this.min,
    required this.max,
  });

  final MoneyWire min;
  final MoneyWire max;

  factory StorefrontPriceOfferRange.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferRange(
        min: MoneyWire.fromJson(json['min'] as Map<String, dynamic>),
        max: MoneyWire.fromJson(json['max'] as Map<String, dynamic>),
      );
}

/// Whether the shopper can make another offer on the item, and [from] when.
class StorefrontPriceOfferTryAgain {
  const StorefrontPriceOfferTryAgain({
    required this.allowed,
    required this.from,
    required this.reason,
    required this.left,
  });

  final bool allowed;
  final String? from;
  final String? reason;
  final int left;

  factory StorefrontPriceOfferTryAgain.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferTryAgain(
        allowed: json['allowed'] as bool,
        from: json['from'] as String?,
        reason: json['reason'] as String?,
        left: _int(json['left']),
      );
}

/// One step of a price offer.
class StorefrontPriceOfferStep {
  const StorefrontPriceOfferStep({
    required this.by,
    required this.action,
    required this.unitPrice,
    required this.at,
  });

  /// `SHOPPER`, `STORE`, `SYSTEM` (open).
  final String by;
  final String action;
  final MoneyWire? unitPrice;
  final String at;

  factory StorefrontPriceOfferStep.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOfferStep(
        by: json['by'] as String,
        action: json['action'] as String,
        unitPrice: _money(json['unitPrice']),
        at: json['at'] as String,
      );
}

/// A price negotiated for one item: for exactly this variant, options and
/// quantity.
class StorefrontPriceOffer {
  const StorefrontPriceOffer({
    required this.id,
    required this.status,
    required this.branchId,
    required this.productId,
    required this.variantId,
    required this.name,
    required this.image,
    required this.variantNames,
    required this.options,
    required this.quantity,
    required this.listUnitPrice,
    required this.shopperLastPrice,
    required this.storeLastPrice,
    required this.agreedUnitPrice,
    required this.replyBy,
    required this.holdUntil,
    required this.windows,
    required this.declineReason,
    required this.counterRange,
    required this.actions,
    required this.canOrder,
    required this.orderId,
    required this.tryAgain,
    required this.history,
    required this.createdAt,
  });

  final String id;

  /// Open: `AWAITING_STORE`, `AWAITING_CUSTOMER`, `ACCEPTED`. Ended: `USED`,
  /// `LAPSED`, `DECLINED`, `WITHDRAWN`, `EXPIRED`, `CANCELLED`. Treat an unknown
  /// value as ended.
  final String status;

  /// The store or branch that sells the item.
  final String branchId;
  final String productId;
  final String? variantId;
  final String name;
  final String? image;
  final List<String> variantNames;
  final List<StorefrontBagItemOption> options;
  final int quantity;
  final MoneyWire listUnitPrice;
  final MoneyWire? shopperLastPrice;
  final MoneyWire? storeLastPrice;
  final MoneyWire? agreedUnitPrice;

  /// Whoever's turn it is answers before this.
  final String? replyBy;

  /// The agreed price can be bought until this.
  final String? holdUntil;
  final StorefrontPriceOfferWindows windows;
  final String? declineReason;
  final StorefrontPriceOfferRange? counterRange;

  /// What the shopper can do now: `ACCEPT`, `COUNTER`, `DECLINE`, `WITHDRAW`
  /// (open).
  final List<String> actions;

  /// Send [id] as the `priceOfferId` of a bag item to buy at the agreed price.
  final bool canOrder;

  /// The unpaid order holding the price; when it is cancelled the price is
  /// free again.
  final String? orderId;
  final StorefrontPriceOfferTryAgain? tryAgain;
  final List<StorefrontPriceOfferStep> history;
  final String createdAt;

  factory StorefrontPriceOffer.fromJson(Map<String, dynamic> json) =>
      StorefrontPriceOffer(
        id: json['id'] as String,
        status: json['status'] as String,
        branchId: json['branchId'] as String,
        productId: json['productId'] as String,
        variantId: json['variantId'] as String?,
        name: json['name'] as String,
        image: json['image'] as String?,
        variantNames: _strings(json['variantNames']),
        options: _list(json['options'], StorefrontBagItemOption.fromJson),
        quantity: _int(json['quantity']),
        listUnitPrice:
            MoneyWire.fromJson(json['listUnitPrice'] as Map<String, dynamic>),
        shopperLastPrice: _money(json['shopperLastPrice']),
        storeLastPrice: _money(json['storeLastPrice']),
        agreedUnitPrice: _money(json['agreedUnitPrice']),
        replyBy: json['replyBy'] as String?,
        holdUntil: json['holdUntil'] as String?,
        windows: StorefrontPriceOfferWindows.fromJson(
            json['windows'] as Map<String, dynamic>),
        declineReason: json['declineReason'] as String?,
        counterRange:
            castData(json['counterRange'], StorefrontPriceOfferRange.fromJson),
        actions: _strings(json['actions']),
        canOrder: json['canOrder'] as bool,
        orderId: json['orderId'] as String?,
        tryAgain:
            castData(json['tryAgain'], StorefrontPriceOfferTryAgain.fromJson),
        history: _list(json['history'], StorefrontPriceOfferStep.fromJson),
        createdAt: json['createdAt'] as String,
      );
}
