import 'dart:convert';

import 'package:http/http.dart' as http;

import 'errors.dart';
import 'json.dart';
import 'types.dart';

class WaysdropClient {
  WaysdropClient({
    required String apiKey,
    String? baseUrl,
    this.timeout = const Duration(seconds: 30),
    this.displayCurrency,
    this.correlationId,
    http.Client? httpClient,
  })  : _apiKey = apiKey,
        _baseUrl =
            (baseUrl ?? inferBaseUrl(apiKey)).replaceAll(RegExp(r'/$'), ''),
        _http = httpClient ?? http.Client() {
    validateApiKey(apiKey);
  }

  final String _apiKey;
  final String _baseUrl;
  final http.Client _http;
  final Duration timeout;
  final String? displayCurrency;
  final String? correlationId;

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

  Future<CreateDeliveryResponse> createDeliveryRequest(
    Map<String, dynamic> body, {
    String? currency,
  }) async =>
      castData(
        await _post('/api/request', _withCurrency(body, currency),
            currency: currency),
        CreateDeliveryResponse.fromJson,
      )!;

  Future<CancelDeliveryResponse> cancelDeliveryRequest(
          String deliveryId) async =>
      castData(
        await _post('/api/request/$deliveryId/cancel', {}),
        CancelDeliveryResponse.fromJson,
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
    await _request('DELETE', '/api/package/$packageId');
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
        await _get('/api/deliveries/$deliveryId',
            query: _currencyQuery(currency)),
        DeliveryDetail.fromJson,
      )!;

  Future<Map<String, dynamic>> getPaymentByExternalReference(
      String externalReference) async {
    final encoded = Uri.encodeComponent(externalReference);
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

  Future<dynamic> _get(String path, {Map<String, String>? query}) =>
      _request('GET', path, query: query);

  Future<dynamic> _post(String path, Map<String, dynamic> body,
          {String? currency}) =>
      _request('POST', path, body: body, query: _currencyQuery(currency));

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{
      'api-key': _apiKey,
      'Accept': 'application/json',
      if (correlationId != null) 'X-Correlation-Id': correlationId!,
      if (body != null) 'Content-Type': 'application/json',
    };

    final response = await _http
        .send(
          http.Request(method, uri)
            ..headers.addAll(headers)
            ..body = body != null ? jsonEncode(body) : '',
        )
        .timeout(timeout);

    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 204) return null;

    final parsed =
        responseBody.isEmpty ? <String, dynamic>{} : jsonDecode(responseBody);

    if (response.statusCode >= 400) {
      final map = parsed is Map<String, dynamic> ? parsed : <String, dynamic>{};
      throw WaysdropException(
        map['message']?.toString() ?? response.reasonPhrase ?? 'request failed',
        statusCode: (map['statusCode'] as int?) ?? response.statusCode,
        details: map['details'] as Map<String, dynamic>?,
        quota: map['quota'] as Map<String, dynamic>?,
        path: map['path'] as String?,
      );
    }

    if (parsed is Map<String, dynamic> &&
        parsed['success'] == true &&
        parsed.containsKey('data')) {
      return parsed['data'];
    }
    return parsed;
  }

  void close() => _http.close();
}
