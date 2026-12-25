import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import 'api_exceptions.dart';

class ApiClient {
  ApiClient({
    http.Client? httpClient,
    Uri? baseUri,
    this.requestTimeout = ApiConstants.requestTimeout,
    this.tokenProvider,
    Future<void> Function()? onUnauthorized,
  }) : _httpClient = httpClient ?? http.Client(),
       _baseUri = baseUri ?? Uri.parse(ApiConstants.baseUrl),
       _unauthorizedHandler = onUnauthorized;

  final http.Client _httpClient;
  final Uri _baseUri;
  final Duration requestTimeout;
  final Future<String?> Function()? tokenProvider;
  Future<void> Function()? _unauthorizedHandler;
  Future<void>? _unauthorizedHandling;

  bool get hasUnauthorizedHandler => _unauthorizedHandler != null;

  void setUnauthorizedHandler(Future<void> Function()? handler) {
    _unauthorizedHandler = handler;
  }

  Future<dynamic> get(String path, {Map<String, String>? headers}) {
    return _request('GET', path, headers: headers);
  }

  Future<dynamic> post(
    String path,
    Object? body, {
    Map<String, String>? headers,
  }) {
    return _request('POST', path, body: body, headers: headers);
  }

  Future<dynamic> put(
    String path,
    Object? body, {
    Map<String, String>? headers,
  }) {
    return _request('PUT', path, body: body, headers: headers);
  }

  Future<dynamic> delete(String path, {Map<String, String>? headers}) {
    return _request('DELETE', path, headers: headers);
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) async {
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };
    final uri = _baseUri.resolve(path);
    final isLoginRequest = method == 'POST' && uri.path == ApiEndpoints.login;
    if (isLoginRequest) {
      requestHeaders.removeWhere(
        (key, _) => key.toLowerCase() == 'authorization',
      );
    } else if (tokenProvider != null) {
      final token = await tokenProvider!();
      if (token != null && token.isNotEmpty) {
        requestHeaders['Authorization'] = 'Bearer $token';
      }
    }
    final encodedBody = body == null ? null : jsonEncode(body);

    late final http.Response response;
    try {
      response = await _send(
        method,
        uri,
        requestHeaders,
        encodedBody,
      ).timeout(requestTimeout);
    } on TimeoutException {
      throw const ApiTimeoutException();
    } on IOException {
      throw const ApiNetworkException();
    } on http.ClientException {
      throw const ApiNetworkException();
    }

    final responseBody = _decodeBody(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final exception = apiExceptionForStatus(
        response.statusCode,
        _errorMessage(responseBody, response.statusCode),
      );
      if (response.statusCode == 401 && !isLoginRequest) {
        await _notifyUnauthorized();
      }
      throw exception;
    }

    return responseBody;
  }

  Future<http.Response> _send(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
  ) {
    return switch (method) {
      'GET' => _httpClient.get(uri, headers: headers),
      'POST' => _httpClient.post(uri, headers: headers, body: body),
      'PUT' => _httpClient.put(uri, headers: headers, body: body),
      'DELETE' => _httpClient.delete(uri, headers: headers),
      _ => throw ArgumentError.value(method, 'method', 'Méthode HTTP inconnue'),
    };
  }

  dynamic _decodeBody(http.Response response) {
    if (response.statusCode == 204 || response.bodyBytes.isEmpty) return null;

    try {
      final body = utf8.decode(response.bodyBytes);
      if (body.trim().isEmpty) return null;
      return jsonDecode(body);
    } on FormatException {
      throw const ApiFormatException();
    }
  }

  String? _errorMessage(dynamic data, int statusCode) {
    if (data is! Map) return null;

    final message = data['message']?.toString();
    final validationErrors = data['validationErrors'];
    if (statusCode == 400 && validationErrors is Map) {
      final details = validationErrors.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
      if (details.isNotEmpty) {
        return [message, details].whereType<String>().join('\n');
      }
    }
    return message ?? data['error']?.toString();
  }

  Future<void> _notifyUnauthorized() {
    final activeHandling = _unauthorizedHandling;
    if (activeHandling != null) return activeHandling;

    final handler = _unauthorizedHandler;
    if (handler == null) return Future<void>.value();

    final handling = handler();
    _unauthorizedHandling = handling;
    return handling.whenComplete(() {
      if (identical(_unauthorizedHandling, handling)) {
        _unauthorizedHandling = null;
      }
    });
  }

  void close() {
    _httpClient.close();
  }
}
