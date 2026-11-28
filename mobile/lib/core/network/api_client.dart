import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';

/// Stateless HTTP client that attaches bearer auth and normalizes JSON errors.
class ApiClient {
  ApiClient({
    required http.Client httpClient,
    required String? Function() readToken,
    String? baseUrl,
    Duration? timeout,
    void Function()? onUnauthorized,
  }) : this._internal(
         httpClient: httpClient,
         readToken: readToken,
         baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
         timeout: timeout ?? AppConfig.requestTimeout,
         onUnauthorized: onUnauthorized,
       );

  ApiClient._internal({
    required this._httpClient,
    required this._readToken,
    required this._baseUrl,
    required this._timeout,
    this._onUnauthorized,
  });

  final http.Client _httpClient;
  final String? Function() _readToken;
  final String _baseUrl;
  final Duration _timeout;
  final void Function()? _onUnauthorized;

  Future<dynamic> get(String path) => request(path, method: 'GET');

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      request(path, method: 'POST', body: body);

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      request(path, method: 'PATCH', body: body);

  Future<dynamic> delete(String path) => request(path, method: 'DELETE');

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
    bool allowUnauthorizedCallback = true,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = _readToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    late http.Response response;
    try {
      final req = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      final streamed = await _httpClient.send(req).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw const ApiException(
        'Could not reach Clops GTM. Check the API address and try again.',
      );
    }

    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = response.body;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && allowUnauthorizedCallback) {
        _onUnauthorized?.call();
      }
      final detail = data is Map ? (data['detail'] ?? data['message']) : null;
      throw ApiException(
        detail?.toString() ?? 'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    return data;
  }
}
