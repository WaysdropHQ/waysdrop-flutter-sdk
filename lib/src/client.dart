import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'errors.dart';
import 'json.dart';
import 'multi_stop.dart';
import 'safety.dart';
import 'storefront.dart';
import 'types.dart';
import 'uploads.dart';
import 'webhook_endpoints.dart';

final _idempotencyKey = RegExp(r'^[A-Za-z0-9_.:-]{1,255}$');

void _checkIdempotencyKey(String key) {
  if (_idempotencyKey.hasMatch(key)) return;
  throw ArgumentError.value(
      key, 'idempotencyKey', r'must match ^[A-Za-z0-9_.:-]{1,255}$');
}

/// What [StorefrontApi] and [WebhooksApi] send through (see `WaysdropClient._storefrontSend`).
typedef StorefrontTransport = Future<dynamic> Function(
  String method,
  String path, {
  Object? body,
  Map<String, dynamic>? query,
  String? shopperToken,
  bool shopperRequired,
  String? idempotencyKey,
});

class WaysdropClient {
  WaysdropClient({
    required String apiKey,
    String? baseUrl,
    this.timeout = const Duration(seconds: 30),
    this.displayCurrency,
    this.correlationId,
    http.Client? httpClient,
  })  : _apiKey = apiKey,
        _baseUrl = checkedBaseUrl(baseUrl ?? inferBaseUrl(apiKey), 'baseUrl'),
        _http = httpClient ?? http.Client() {
    validateApiKey(apiKey);
  }

  final String _apiKey;
  final String _baseUrl;
  final http.Client _http;
  final Duration timeout;
  final String? displayCurrency;
  final String? correlationId;

  /// The Storefront API (`/api/stores`, API 3.1.0): sell your own stores on
  /// your own site. Secret key only. Its routes never take the client's
  /// display currency: pass `currency` where a call has it.
  late final StorefrontApi storefront = StorefrontApi(_storefrontSend);

  /// Webhook setup (`/v2/webhooks`): tell Waysdrop which address of yours to
  /// call when something happens, see what was sent, and send it again. Secret
  /// key only, so from your own server, never inside an app. None of it is
  /// billed, and its routes never take the client's display currency. To check
  /// a webhook you receive, use `constructWebhookEventV2`.
  late final WebhooksApi webhooks = WebhooksApi(_storefrontSend);

  /// Upload photos of packages (`POST /file/bulk-upload?use=delivery`): 1 to 7
  /// images of up to 9 MB each, JPG, PNG, WebP, GIF or AVIF. You get one entry
  /// per image, in your order; give an address to a package as its `image`
  /// within 24 hours.
  ///
  /// A wrong file throws an [ArgumentError] before anything is sent. The files
  /// go without their names. One billed call however many images; many large
  /// photos can need a longer [timeout].
  Future<UploadImagesResponse> uploadImages(List<ImageFile> files) async {
    final form = await imagesForm(files);
    return castData(
      await _request(
        'POST',
        '/file/bulk-upload',
        query: const {'use': 'delivery'},
        bytes: form.bytes,
        contentType: form.contentType,
      ),
      UploadImagesResponse.fromJson,
    )!;
  }

  Future<AccountSummary> getAccount() async =>
      castData(await _get('/api/account'), AccountSummary.fromJson)!;

  Future<List<FleetType>> listFleetTypes() async =>
      castList(await _get('/api/fleet-types'), FleetType.fromJson);

  Future<List<CountryLocation>> listCountries(
          {String? search, int? limit}) async =>
      castList(
        await _get('/api/countries',
            query: _filter({'search': search, 'limit': limit?.toString()})),
        CountryLocation.fromJson,
      );

  Future<List<StateLocation>> listStates({String? search, int? limit}) async =>
      castList(
        await _get('/api/states',
            query: _filter({'search': search, 'limit': limit?.toString()})),
        StateLocation.fromJson,
      );

  Future<List<CityLocation>> listCities({String? search, int? limit}) async =>
      castList(
        await _get('/api/cities',
            query: _filter({'search': search, 'limit': limit?.toString()})),
        CityLocation.fromJson,
      );

  Future<RouteDataResponse> getRoute(
    Map<String, dynamic> origin,
    Map<String, dynamic> destination,
  ) async =>
      castData(
        await _post(
            '/api/route', {'origin': origin, 'destination': destination}),
        RouteDataResponse.fromJson,
      )!;

  Future<PricingResponse> getPricing(Map<String, dynamic> body,
          {String? currency}) async =>
      castData(
        await _post('/api/pricing', _withCurrency(body, currency),
            currency: currency),
        PricingResponse.fromJson,
      )!;

  /// Create a delivery (`POST /api/request`).
  ///
  /// [idempotencyKey] (optional, `^[A-Za-z0-9_.:-]{1,255}$`; a bad one fails
  /// with [ArgumentError] before any request) makes a retry safe: use a new key
  /// for each delivery, and the same key with the same body on every retry of
  /// it. You then get the first delivery back and are charged once. The same
  /// key with another body is a 409 `IDEMPOTENCY_KEY_REUSED`: nothing is
  /// created or charged. Without a key, every call creates a delivery.
  Future<CreateDeliveryResponse> createDeliveryRequest(
    Map<String, dynamic> body, {
    String? currency,
    String? idempotencyKey,
  }) async {
    if (idempotencyKey != null) _checkIdempotencyKey(idempotencyKey);
    return castData(
      await _request(
        'POST',
        '/api/request',
        body: _withCurrency(body, currency),
        query: _currencyQuery(currency),
        extraHeaders: {
          if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
        },
      ),
      CreateDeliveryResponse.fromJson,
    )!;
  }

  Future<CancelDeliveryResponse> cancelDeliveryRequest(
          String deliveryId) async =>
      castData(
        await _post('/api/request/${pathSegment(deliveryId)}/cancel', {}),
        CancelDeliveryResponse.fromJson,
      )!;

  /// Send the pickup contact a new link to confirm the courier's code
  /// (`POST /api/deliveries/{deliveryId}/collection-link`). The old link stops
  /// working. Use it when they did not get the link, or lost it.
  ///
  /// 1 a minute and 5 a day per pickup. It throws a [WaysdropException] with a
  /// code from [collectionLinkErrorStatus]. On `COLLECTION_LINK_LIMIT`,
  /// [WaysdropException.retryAfterSeconds] says how long to wait.
  Future<ResendCollectionLinkResponse> resendCollectionLink(
          String deliveryId) async =>
      castData(
        await _request('POST',
            '/api/deliveries/${pathSegment(deliveryId)}/collection-link'),
        ResendCollectionLinkResponse.fromJson,
      )!;

  Future<DeliveryPackage> createOrUpdatePackage(
    Map<String, dynamic> body, {
    String? currency,
  }) async =>
      castData(
        await _post('/api/package', _withCurrency(body, currency),
            currency: currency),
        DeliveryPackage.fromJson,
      )!;

  Future<void> deletePackage(String packageId) async {
    await _request('DELETE', '/api/package/${pathSegment(packageId)}');
  }

  Future<List<DeliveryPackage>> listPackages({String? currency}) async =>
      castList(
        await _get('/api/packages', query: _currencyQuery(currency)),
        DeliveryPackage.fromJson,
      );

  Future<MerchantWallet> getWallet({String? currency}) async => castData(
      await _get('/api/wallet', query: _currencyQuery(currency)),
      MerchantWallet.fromJson)!;

  Future<PaymentCheckoutResponse> createPaymentCheckout(
    Map<String, dynamic> body, {
    String? currency,
  }) async =>
      castData(
        await _post('/api/payments/checkout', _withCurrency(body, currency),
            currency: currency),
        PaymentCheckoutResponse.fromJson,
      )!;

  Future<ExchangeRateResponse> getExchangeRate(String from, String to) async =>
      castData(
        await _get('/api/exchange-rate', query: {'from': from, 'to': to}),
        ExchangeRateResponse.fromJson,
      )!;

  /// An estimate to show people. Never use it to charge or to pay out.
  Future<ConvertCurrencyResponse> convertCurrency(
          double amount, String from, String to) async =>
      castData(
        await _get('/api/convert',
            query: {'amount': amount.toString(), 'from': from, 'to': to}),
        ConvertCurrencyResponse.fromJson,
      )!;

  Future<ListDeliveriesResponse> listDeliveries(
          {Map<String, String>? params}) async =>
      castData(await _get('/api/deliveries', query: params),
          ListDeliveriesResponse.fromJson)!;

  Future<DeliveryDetail> getDelivery(String deliveryId,
          {String? currency}) async =>
      castData(
        await _get('/api/deliveries/${pathSegment(deliveryId)}',
            query: _currencyQuery(currency)),
        DeliveryDetail.fromJson,
      )!;

  /// Price up to 10 pickups and 20 drop-offs as one delivery
  /// (`POST /api/deliveries/quote`). Free. Sends the body as given: no
  /// currency in the query or the body, no idempotency key.
  ///
  /// The quote checks phones only on drop-offs with `payOnDelivery`; the
  /// create checks them all, so a quote can succeed and its create fail with
  /// `RECIPIENT_PHONE_REQUIRED`.
  Future<MultiStopQuote> quoteMultiStopDelivery(
          DeliveryStopsRequest body) async =>
      castData(
        await _request('POST', '/api/deliveries/quote', body: body.toJson()),
        MultiStopQuote.fromJson,
      )!;

  /// Book a quote or the stops (`POST /api/deliveries`).
  ///
  /// [idempotencyKey] is required (`^[A-Za-z0-9_.:-]{1,255}$`; a bad one
  /// fails with [ArgumentError] before any request): use one per booking and
  /// reuse it on every retry. The same key with another body is a 409
  /// `IDEMPOTENCY_KEY_REUSED`: use a new key for a new booking. [currency] goes
  /// in the query (else the
  /// client's display currency); the body never carries a currency.
  /// `requireDeliveryProofCode: false` is ignored by the server when any
  /// drop-off has `payOnDelivery`. A 422 `RECIPIENT_PHONE_REQUIRED` throws a
  /// [RecipientPhoneRequiredException].
  Future<MultiStopDeliveryResult> createMultiStopDelivery(
    CreateMultiStopDelivery body, {
    required String idempotencyKey,
    String? currency,
  }) async {
    _checkIdempotencyKey(idempotencyKey);
    return castData(
      await _request(
        'POST',
        '/api/deliveries',
        body: body.toJson(),
        query: _currencyQuery(currency),
        extraHeaders: {'Idempotency-Key': idempotencyKey},
      ),
      MultiStopDeliveryResult.fromJson,
    )!;
  }

  Future<Map<String, dynamic>> getPaymentByExternalReference(
      String externalReference) async {
    final encoded = pathSegment(externalReference);
    final data = await _get('/api/payments/by-external-reference/$encoded');
    return Map<String, dynamic>.from(data as Map);
  }

  Map<String, String> _filter(Map<String, String?> input) {
    return {
      for (final e in input.entries)
        if (e.value != null) e.key: e.value!
    };
  }

  Map<String, dynamic> _withCurrency(
      Map<String, dynamic> body, String? currency) {
    final c = currency ?? displayCurrency;
    if (c != null && !body.containsKey('currency')) {
      return {...body, 'currency': c};
    }
    return body;
  }

  Map<String, String>? _currencyQuery(String? currency) {
    final c = currency ?? displayCurrency;
    return c != null ? {'currency': c} : null;
  }

  /// The transport of [storefront] and [webhooks]: no display currency is ever added, a
  /// malformed [idempotencyKey] and an empty required [shopperToken] throw
  /// [ArgumentError] before any request, and the shopper token goes in the
  /// `X-Shopper-Token` header only.
  Future<dynamic> _storefrontSend(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    String? shopperToken,
    bool shopperRequired = false,
    String? idempotencyKey,
  }) {
    if (idempotencyKey != null) _checkIdempotencyKey(idempotencyKey);
    // A token that is given must be non-empty; a required one must be given.
    if (shopperToken == null ? shopperRequired : shopperToken.isEmpty) {
      throw ArgumentError.value('', 'shopperToken',
          'shopperToken is required: sign the shopper in first');
    }
    // `dart:io` would repeat a token it can't send in the text of its error.
    if (shopperToken != null && !visibleAscii.hasMatch(shopperToken)) {
      throw ArgumentError(
          'shopperToken has a space, line break or other character that '
          'can\'t be in it. It was not sent.');
    }
    return _request(
      method,
      path,
      body: body,
      // An empty query would leave a bare `?` on the URL.
      query: (query == null || query.isEmpty) ? null : query,
      extraHeaders: {
        if (shopperToken != null) 'X-Shopper-Token': shopperToken,
        if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
      },
    );
  }

  Future<dynamic> _get(String path, {Map<String, String>? query}) =>
      _request('GET', path, query: query);

  Future<dynamic> _post(String path, Map<String, dynamic> body,
          {String? currency}) =>
      _request('POST', path, body: body, query: _currencyQuery(currency));

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    Uint8List? bytes,
    String? contentType,
    Map<String, dynamic>? query,
    Map<String, String>? extraHeaders,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    // Caller headers first, so they can never override auth.
    final headers = <String, String>{
      ...?extraHeaders,
      'api-key': _apiKey,
      'Accept': 'application/json',
      if (correlationId != null) 'X-Correlation-Id': correlationId!,
      if (body != null) 'Content-Type': 'application/json',
      if (contentType != null) 'Content-Type': contentType,
    };

    final abort = Completer<void>();
    final request =
        http.AbortableRequest(method, uri, abortTrigger: abort.future)
          // Followed, a redirect would carry the key to another address.
          ..followRedirects = false
          ..headers.addAll(headers);
    // Bytes go as `bodyBytes`: `body` would add a character set to their type.
    if (bytes != null) {
      request.bodyBytes = bytes;
    } else {
      request.body = body != null ? jsonEncode(body) : '';
    }

    // The limit covers the whole answer, its body too.
    final response = await _http
        .send(request)
        .then(http.Response.fromStream)
        .timeout(timeout, onTimeout: () {
      abort.complete();
      throw TimeoutException('No answer from Waysdrop', timeout);
    });

    final status = response.statusCode;
    Never fail(Map<String, dynamic> body) => throw waysdropExceptionFrom(
          body,
          statusCode: status,
          reasonPhrase: response.reasonPhrase,
          retryAfter: _header(response.headers, 'retry-after'),
          correlationId: _header(response.headers, 'x-correlation-id'),
        );
    // The text of an answer that is not ours is never repeated.
    Never notOurs() =>
        fail({'message': 'The answer (status $status) is not from Waysdrop.'});

    if (status >= 300 && status < 400) {
      fail({
        'message': 'The answer is a redirect (status $status). It is not '
            'followed, because your key would go along.'
      });
    }
    if (status == 204) return null;

    Object? parsed;
    try {
      final text = utf8.decode(response.bodyBytes);
      parsed = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
    } on FormatException {
      notOurs();
    }

    if (status >= 400) {
      // An error is always an object: `null` or a text is somebody else's.
      fail(parsed is Map<String, dynamic> ? parsed : notOurs());
    }

    if (parsed is Map<String, dynamic> &&
        parsed['success'] == true &&
        parsed.containsKey('data')) {
      return parsed['data'];
    }
    return parsed;
  }

  /// A response header by name, whatever case the HTTP client kept.
  String? _header(Map<String, String> headers, String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }

  void close() => _http.close();
}
