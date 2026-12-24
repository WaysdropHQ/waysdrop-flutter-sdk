// The Storefront API client (`client.storefront`): `catalogue`, `stock`,
// `shoppers`, `orders`, `returns` and `priceOffers`. No call adds the client's display
// currency. A malformed idempotency key and an empty shopper token throw an
// [ArgumentError] before any request (a missing one is a compile error: the
// arguments are `required`).

import 'client.dart' show StorefrontTransport;
import 'json.dart';
import 'safety.dart';
import 'storefront_types.dart';

/// `client.storefront`: the six groups.
class StorefrontApi {
  StorefrontApi(StorefrontTransport send)
      : catalogue = StorefrontCatalogue._(send),
        stock = StorefrontStock._(send),
        shoppers = StorefrontShoppers._(send),
        orders = StorefrontOrders._(send),
        returns = StorefrontReturns._(send),
        priceOffers = StorefrontPriceOffers._(send);

  /// Stores, branches, products, offers and product sync.
  final StorefrontCatalogue catalogue;

  /// A branch's stock, read and set row by row.
  final StorefrontStock stock;

  /// Sign a shopper in with a one-time code, and out.
  final StorefrontShoppers shoppers;

  /// Quote a bag, place an order, read and list orders.
  final StorefrontOrders orders;

  /// An order's return: status, quote, booking.
  final StorefrontReturns returns;

  /// Prices a shopper offers your store.
  final StorefrontPriceOffers priceOffers;
}

String _storePath(String storeId, [String rest = '']) =>
    '/api/stores/${pathSegment(storeId)}$rest';

Map<String, dynamic> _query(Map<String, Object?> input) => {
      for (final e in input.entries)
        if (e.value != null) e.key: e.value
    };

Map<String, dynamic> _page(int? limit, String? cursor) =>
    _query({'limit': limit?.toString(), 'cursor': cursor});

StorefrontPage<T> _pageOf<T>(
        dynamic raw, T Function(Map<String, dynamic>) itemFromJson) =>
    StorefrontPage.fromJson(castData(raw, (m) => m)!, itemFromJson);

// ---------------------------------------------------------------- catalogue

/// Stores, branches, products, offers and product sync. A store that is
/// suspended, inactive or switched off answers 403 `STORE_NOT_TRADING` on every
/// call here except [listStores].
///
/// Outside this group, `shoppers.me`, `shoppers.signOut`, `orders.get`,
/// `orders.list`, `returns` and reading price offers still work for it.
class StorefrontCatalogue {
  StorefrontCatalogue._(this._send);

  final StorefrontTransport _send;

  /// `GET /api/stores`: your account's stores. Stays open for a store that
  /// cannot trade.
  Future<StorefrontPage<StorefrontStore>> listStores(
          {int? limit, String? cursor}) async =>
      _pageOf(
        await _send('GET', '/api/stores', query: _page(limit, cursor)),
        StorefrontStore.fromJson,
      );

  /// `GET /api/stores/{storeId}`.
  Future<StorefrontStore> getStore(String storeId) async => castData(
      await _send('GET', _storePath(storeId)), StorefrontStore.fromJson)!;

  /// `GET .../branches`.
  Future<StorefrontPage<StorefrontBranch>> listBranches(String storeId,
          {int? limit, String? cursor}) async =>
      _pageOf(
        await _send('GET', _storePath(storeId, '/branches'),
            query: _page(limit, cursor)),
        StorefrontBranch.fromJson,
      );

  /// `GET .../products`. `tags` repeat as `tag=key=value` (one per filter, in
  /// order), `ids` are comma-joined (left out when empty), `updatedSince` is
  /// sent as ISO 8601 UTC with a `Z`.
  Future<StorefrontPage<StorefrontProduct>> listProducts(String storeId,
      [ListStorefrontProductsParams params =
          const ListStorefrontProductsParams()]) async {
    final query = <String, dynamic>{
      ..._page(params.limit, params.cursor),
      ..._query({'q': params.q, 'category': params.category}),
      if (params.tags.isNotEmpty)
        'tag': [for (final t in params.tags) '${t.key}=${t.value}'],
      if (params.ids.isNotEmpty) 'ids': params.ids.join(','),
      ..._query({
        'updatedSince': params.updatedSince?.toUtc().toIso8601String(),
        'currency': params.currency,
      }),
    };
    return _pageOf(
      await _send('GET', _storePath(storeId, '/products'), query: query),
      StorefrontProduct.fromJson,
    );
  }

  /// `GET .../products/{idOrSlug}`. [currency] is the display currency of the
  /// prices.
  Future<StorefrontProduct> getProduct(String storeId, String idOrSlug,
          {String? currency}) async =>
      castData(
        await _send(
            'GET', _storePath(storeId, '/products/${pathSegment(idOrSlug)}'),
            query: _query({'currency': currency})),
        StorefrontProduct.fromJson,
      )!;

  /// `GET .../offers`: offers checkout applies by itself and the store pays
  /// for (never Waysdrop-funded ones), audiences `EVERYONE` and `PAST_BUYERS`
  /// only.
  Future<StorefrontPage<StorefrontOffer>> listOffers(String storeId,
          {int? limit, String? cursor, String? currency}) async =>
      _pageOf(
        await _send('GET', _storePath(storeId, '/offers'), query: {
          ..._page(limit, cursor),
          ..._query({'currency': currency})
        }),
        StorefrontOffer.fromJson,
      );

  /// `POST .../products/sync`: create and update products by SKU.
  /// [idempotencyKey] is required (`^[A-Za-z0-9_.:-]{1,255}$`, checked before
  /// any request). The answer is 200 even when rows fail: read each row's
  /// `status`.
  Future<StorefrontProductSyncResult> syncProducts(
    String storeId,
    StorefrontProductSyncRequest body, {
    required String idempotencyKey,
  }) async =>
      castData(
        await _send('POST', _storePath(storeId, '/products/sync'),
            body: body.toJson(), idempotencyKey: idempotencyKey),
        StorefrontProductSyncResult.fromJson,
      )!;
}

// ---------------------------------------------------------------- stock

/// A branch's stock. 403 `STORE_NOT_TRADING` when the store cannot trade.
class StorefrontStock {
  StorefrontStock._(this._send);

  final StorefrontTransport _send;

  String _path(String storeId, String branchId) =>
      _storePath(storeId, '/branches/${pathSegment(branchId)}/stock');

  /// `GET .../branches/{branchId}/stock`. Pass the store's own id as
  /// [branchId] for the main store. To sell from a branch, order with the row's
  /// `branchVariantId`, or its `branchProductId` when that is null.
  Future<StorefrontPage<StorefrontBranchStock>> list(
          String storeId, String branchId,
          {int? limit, String? cursor}) async =>
      _pageOf(
        await _send('GET', _path(storeId, branchId),
            query: _page(limit, cursor)),
        StorefrontBranchStock.fromJson,
      );

  /// `PUT .../branches/{branchId}/stock` with `{"items": rows}` (at most 500
  /// rows). [idempotencyKey] is required and checked before any request. The
  /// answer is 200 even when rows fail: read each row's `status`.
  Future<StorefrontStockPushResult> set(
    String storeId,
    String branchId,
    List<StorefrontStockRow> rows, {
    required String idempotencyKey,
  }) async =>
      castData(
        await _send('PUT', _path(storeId, branchId),
            body: {'items': rows.map((r) => r.toJson()).toList()},
            idempotencyKey: idempotencyKey),
        StorefrontStockPushResult.fromJson,
      )!;
}

// ---------------------------------------------------------------- shoppers

/// Sign a shopper in with a one-time code, and out. Keep the shopper token on
/// your server and pass it per call (sent as `X-Shopper-Token`, never in the
/// URL). It ends 30 minutes after its last use, at the latest 2 hours after
/// sign-in, and never changes.
class StorefrontShoppers {
  StorefrontShoppers._(this._send);

  final StorefrontTransport _send;

  /// `POST .../shoppers/login-code`: send a 6-digit code to a phone or an
  /// email.
  Future<StorefrontLoginCodeSent> sendCode(
          String storeId, StorefrontLoginCodeRequest body) async =>
      castData(
        await _send('POST', _storePath(storeId, '/shoppers/login-code'),
            body: body.toJson()),
        StorefrontLoginCodeSent.fromJson,
      )!;

  /// `POST .../shoppers/verify`: the same contact, the `loginId` and the code.
  /// Returns the shopper token. On staging the code is always `000000`.
  Future<StorefrontShopperSession> verify(
          String storeId, StorefrontVerifyRequest body) async =>
      castData(
        await _send('POST', _storePath(storeId, '/shoppers/verify'),
            body: body.toJson()),
        StorefrontShopperSession.fromJson,
      )!;

  /// `GET .../shoppers/me`: the shopper and their orders.
  Future<StorefrontShopper> me(
    String storeId, {
    required String shopperToken,
    int? limit,
    String? cursor,
  }) async =>
      castData(
        await _send('GET', _storePath(storeId, '/shoppers/me'),
            query: _page(limit, cursor),
            shopperToken: shopperToken,
            shopperRequired: true),
        StorefrontShopper.fromJson,
      )!;

  /// `POST .../shoppers/sign-out`: end this shopper token at once. The
  /// shopper's other sign-ins stay.
  ///
  /// `SHOPPER_TOKEN_INVALID` means it had ended already: treat it as signed
  /// out. After any other failure the token may still work: send the sign-out
  /// again.
  Future<void> signOut(String storeId, {required String shopperToken}) async {
    await _send('POST', _storePath(storeId, '/shoppers/sign-out'),
        shopperToken: shopperToken, shopperRequired: true);
  }
}

// ---------------------------------------------------------------- orders

/// Quote a bag, place an order, read and list orders. When the store cannot
/// trade, [quote] and [create] answer 403 `STORE_NOT_TRADING`; [get] and [list]
/// still work.
class StorefrontOrders {
  StorefrontOrders._(this._send);

  final StorefrontTransport _send;

  /// `POST .../quote`. With a [shopperToken], offers the shopper qualifies for
  /// are included.
  Future<StorefrontBagQuote> quote(
    String storeId,
    StorefrontQuoteRequest body, {
    String? shopperToken,
  }) async =>
      castData(
        await _send('POST', _storePath(storeId, '/quote'),
            body: body.toJson(), shopperToken: shopperToken),
        StorefrontBagQuote.fromJson,
      )!;

  /// `POST .../orders`. [shopperToken] and [idempotencyKey] are both required
  /// and checked before any request. A total that changed since the quote is
  /// 409 `TOTAL_CHANGED` (`details['total']` is the new one).
  Future<StorefrontOrderPlaced> create(
    String storeId,
    StorefrontCreateOrderRequest body, {
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      castData(
        await _send('POST', _storePath(storeId, '/orders'),
            body: body.toJson(),
            shopperToken: shopperToken,
            shopperRequired: true,
            idempotencyKey: idempotencyKey),
        StorefrontOrderPlaced.fromJson,
      )!;

  /// `GET .../orders/{orderId}`. [shopperToken] is optional.
  Future<StorefrontOrder> get(String storeId, String orderId,
          {String? shopperToken}) async =>
      castData(
        await _send(
            'GET', _storePath(storeId, '/orders/${pathSegment(orderId)}'),
            shopperToken: shopperToken),
        StorefrontOrder.fromJson,
      )!;

  /// `GET .../orders`: the orders of this store and its branches placed with
  /// any of your account's API keys, newest first. No shopper token, and
  /// nothing about the shopper.
  ///
  /// To catch up after your server was down, pass the time of your last good
  /// read, less a minute, and keep it the same on every page. An order can come
  /// twice: save by `orderId`.
  ///
  /// [updatedSince] is sent as ISO 8601 UTC with a `Z`. If you have the time as
  /// text (ISO 8601 with a zone), pass [updatedSinceText] instead: it is sent
  /// as given. Passing both is an [ArgumentError].
  Future<StorefrontPage<StorefrontOrderListItem>> list(
    String storeId, {
    DateTime? updatedSince,
    String? updatedSinceText,
    int? limit,
    String? cursor,
  }) async {
    if (updatedSince != null && updatedSinceText != null) {
      throw ArgumentError('Pass updatedSince or updatedSinceText, not both.');
    }
    final since = updatedSinceText ?? updatedSince?.toUtc().toIso8601String();
    return _pageOf(
      await _send('GET', _storePath(storeId, '/orders'), query: {
        ..._query({'updatedSince': since}),
        ..._page(limit, cursor),
      }),
      StorefrontOrderListItem.fromJson,
    );
  }
}

// ---------------------------------------------------------------- returns

/// An order's return. Every call needs the shopper token. These calls still
/// work when the store cannot trade.
class StorefrontReturns {
  StorefrontReturns._(this._send);

  final StorefrontTransport _send;

  String _path(String storeId, String orderId, [String rest = '']) =>
      _storePath(storeId, '/orders/${pathSegment(orderId)}/return$rest');

  /// `GET .../orders/{orderId}/return`.
  Future<StorefrontReturn> get(String storeId, String orderId,
          {required String shopperToken}) async =>
      castData(
        await _send('GET', _path(storeId, orderId),
            shopperToken: shopperToken, shopperRequired: true),
        StorefrontReturn.fromJson,
      )!;

  /// `POST .../orders/{orderId}/return/quote`.
  Future<StorefrontReturnQuote> quote(
    String storeId,
    String orderId,
    StorefrontReturnQuoteRequest body, {
    required String shopperToken,
  }) async =>
      castData(
        await _send('POST', _path(storeId, orderId, '/quote'),
            body: body.toJson(),
            shopperToken: shopperToken,
            shopperRequired: true),
        StorefrontReturnQuote.fromJson,
      )!;

  /// `POST .../orders/{orderId}/return`. [shopperToken] and [idempotencyKey]
  /// are both required and checked before any request.
  Future<StorefrontReturn> book(
    String storeId,
    String orderId,
    StorefrontReturnBookRequest body, {
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      castData(
        await _send('POST', _path(storeId, orderId),
            body: body.toJson(),
            shopperToken: shopperToken,
            shopperRequired: true,
            idempotencyKey: idempotencyKey),
        StorefrontReturn.fromJson,
      )!;
}

// ---------------------------------------------------------------- price offers

/// Prices a shopper offers your store ("offers" elsewhere are promotions). Your
/// store answers in Waysdrop, not here. Every call needs the shopper token;
/// those that change something also need an idempotency key and a phone sign-in.
class StorefrontPriceOffers {
  StorefrontPriceOffers._(this._send);

  final StorefrontTransport _send;

  String _path(String storeId, [String rest = '']) =>
      _storePath(storeId, '/price-offers$rest');

  Future<StorefrontPriceOffer> _write(String path, Map<String, dynamic>? body,
          String shopperToken, String idempotencyKey) async =>
      castData(
        await _send('POST', path,
            body: body,
            shopperToken: shopperToken,
            shopperRequired: true,
            idempotencyKey: idempotencyKey),
        StorefrontPriceOffer.fromJson,
      )!;

  /// `GET .../price-offers/bounds`: the prices the shopper may offer for an
  /// item.
  Future<StorefrontPriceOfferBounds> bounds(
    String storeId,
    StorefrontPriceOfferItem item, {
    required String shopperToken,
  }) async =>
      castData(
        await _send('GET', _path(storeId, '/bounds'),
            query: {for (final e in item.toJson().entries) e.key: '${e.value}'},
            shopperToken: shopperToken,
            shopperRequired: true),
        StorefrontPriceOfferBounds.fromJson,
      )!;

  /// `POST .../price-offers`: offer the store a price. It can come back already
  /// answered.
  Future<StorefrontPriceOffer> make(
    String storeId,
    StorefrontMakePriceOfferRequest body, {
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      _write(_path(storeId), body.toJson(), shopperToken, idempotencyKey);

  /// `GET .../price-offers`: the shopper's price offers at this store, newest
  /// first.
  Future<StorefrontPage<StorefrontPriceOffer>> list(
    String storeId, {
    required String shopperToken,
    int? limit,
    String? cursor,
  }) async =>
      _pageOf(
        await _send('GET', _path(storeId),
            query: _page(limit, cursor),
            shopperToken: shopperToken,
            shopperRequired: true),
        StorefrontPriceOffer.fromJson,
      );

  /// `GET .../price-offers/{offerId}`.
  Future<StorefrontPriceOffer> get(String storeId, String offerId,
          {required String shopperToken}) async =>
      castData(
        await _send('GET', _path(storeId, '/${pathSegment(offerId)}'),
            shopperToken: shopperToken, shopperRequired: true),
        StorefrontPriceOffer.fromJson,
      )!;

  /// Agree to the store's price.
  Future<StorefrontPriceOffer> accept(
    String storeId,
    String offerId, {
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      _write(_path(storeId, '/${pathSegment(offerId)}/accept'), null,
          shopperToken, idempotencyKey);

  /// Answer the store with another price for one, within `counterRange`.
  Future<StorefrontPriceOffer> counter(
    String storeId,
    String offerId, {
    required String unitPriceMinor,
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      _write(_path(storeId, '/${pathSegment(offerId)}/counter'),
          {'unitPriceMinor': unitPriceMinor}, shopperToken, idempotencyKey);

  /// End the offer. A [note] (at most 200 characters) needs a [reason].
  Future<StorefrontPriceOffer> decline(
    String storeId,
    String offerId, {
    StorefrontPriceOfferDeclineReason? reason,
    String? note,
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      _write(
          _path(storeId, '/${pathSegment(offerId)}/decline'),
          _query({'reason': reason?.wire, 'note': note}),
          shopperToken,
          idempotencyKey);

  /// Take the offer back, or give up an agreed price no order holds.
  Future<StorefrontPriceOffer> withdraw(
    String storeId,
    String offerId, {
    required String shopperToken,
    required String idempotencyKey,
  }) async =>
      _write(_path(storeId, '/${pathSegment(offerId)}/withdraw'), null,
          shopperToken, idempotencyKey);
}
