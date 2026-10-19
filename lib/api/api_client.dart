import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String? code;
  final String message;
  final dynamic rawBody;

  const ApiException({
    required this.statusCode,
    this.code,
    required this.message,
    this.rawBody,
  });

  @override
  String toString() => 'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}

enum AuthType {
  none,
  bearer,
}

class ApiClient {
  final http.Client _httpClient;
  final TokenStore _tokenStore;
  final String? _customBaseUrl;

  ApiClient({
    http.Client? httpClient,
    http.Client? client,
    TokenStore? tokenStore,
    String? baseUrl,
  })  : _httpClient = client ?? httpClient ?? http.Client(),
        _tokenStore = tokenStore ?? ApiConfig.tokenStore,
        _customBaseUrl = baseUrl;

  static const Map<String, String> aliasRedirectMap = {
    '/auth/login': '/api/v1/bases/login',
    '/auth/register': '/api/v1/bases/register',
  };

  String get baseUrl => _customBaseUrl ?? ApiConfig.baseUrl;

  String resolvePath(String path) {
    return aliasRedirectMap[path] ?? path;
  }

  Uri buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final resolvedPath = resolvePath(path);
    final baseUri = Uri.parse(baseUrl);

    // Normalize path combination
    final basePath = baseUri.path.endsWith('/') ? baseUri.path.substring(0, baseUri.path.length - 1) : baseUri.path;
    final appendPath = resolvedPath.startsWith('/') ? resolvedPath : '/$resolvedPath';
    final fullPath = '$basePath$appendPath';

    Map<String, dynamic>? stringParams;
    if (queryParameters != null && queryParameters.isNotEmpty) {
      stringParams = {};
      queryParameters.forEach((key, value) {
        if (value != null) {
          stringParams![key] = value.toString();
        }
      });
    }

    return Uri(
      scheme: baseUri.scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      path: fullPath,
      queryParameters: stringParams,
    );
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) async {
    final uri = buildUri(path, queryParameters);
    final effectiveAuth = authenticated ? AuthType.bearer : auth;
    final finalHeaders = await _prepareHeaders(headers, effectiveAuth);

    try {
      final response = await _httpClient.get(uri, headers: finalHeaders);
      return _processResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'network_error',
        message: 'Network request failed: $e',
        rawBody: e.toString(),
      );
    }
  }

  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) async {
    final uri = buildUri(path, queryParameters);
    final effectiveAuth = authenticated ? AuthType.bearer : auth;
    final finalHeaders = await _prepareHeaders(headers, effectiveAuth);

    try {
      final payload = body != null ? jsonEncode(body) : null;
      final response = await _httpClient.post(uri, headers: finalHeaders, body: payload);
      return _processResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'network_error',
        message: 'Network request failed: $e',
        rawBody: e.toString(),
      );
    }
  }

  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) async {
    final uri = buildUri(path, queryParameters);
    final effectiveAuth = authenticated ? AuthType.bearer : auth;
    final finalHeaders = await _prepareHeaders(headers, effectiveAuth);

    try {
      final payload = body != null ? jsonEncode(body) : null;
      final response = await _httpClient.put(uri, headers: finalHeaders, body: payload);
      return _processResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'network_error',
        message: 'Network request failed: $e',
        rawBody: e.toString(),
      );
    }
  }

  Future<dynamic> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) async {
    final uri = buildUri(path, queryParameters);
    final effectiveAuth = authenticated ? AuthType.bearer : auth;
    final finalHeaders = await _prepareHeaders(headers, effectiveAuth);

    try {
      final response = await _httpClient.delete(uri, headers: finalHeaders);
      return _processResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'network_error',
        message: 'Network request failed: $e',
        rawBody: e.toString(),
      );
    }
  }

  Future<Map<String, String>> _prepareHeaders(
    Map<String, String>? customHeaders,
    AuthType auth,
  ) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (customHeaders != null) {
      headers.addAll(customHeaders);
    }

    if (auth == AuthType.bearer) {
      final token = await _tokenStore.getToken();
      if (token == null || token.isEmpty) {
        throw const ApiException(
          statusCode: 401,
          code: 'unauthorized',
          message: 'Authentication required. No Bearer token provided.',
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  dynamic _processResponse(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    String message = 'HTTP ${response.statusCode} error';
    String? code;

    if (decoded is Map<String, dynamic>) {
      if (decoded['detail'] != null) {
        message = decoded['detail'].toString();
      } else if (decoded['message'] != null) {
        message = decoded['message'].toString();
      }
      if (decoded['code'] != null) {
        code = decoded['code'].toString();
      }
    } else if (decoded is String && decoded.isNotEmpty) {
      message = decoded;
    }

    throw ApiException(
      statusCode: response.statusCode,
      code: code,
      message: message,
      rawBody: decoded,
    );
  }
}
