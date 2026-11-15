import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:run_to_claim/data/api/api_config.dart';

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

  bool get isNetworkError => statusCode == 0;
  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isForbidden => statusCode == 403;

  /// The endpoint itself doesn't exist (FastAPI's generic 404), as opposed to
  /// a missing resource, which carries a specific message ("User not found").
  bool get isRouteMissing => statusCode == 404 && message == 'Not Found';
  bool get isConflict => statusCode == 409;

  /// A message that is safe to show directly in the UI.
  String get userMessage {
    if (statusCode == 503 || code == 'SERVICE_UNAVAILABLE') {
      return 'The server is temporarily unavailable. Please try again shortly.';
    }
    if (code == 'timeout') {
      return 'The server is taking too long to respond. Please try again.';
    }
    if (isNetworkError) {
      return 'No connection to the server. Check your internet and try again.';
    }
    if (isUnauthorized) {
      return message.isNotEmpty && !message.startsWith('HTTP ')
          ? message
          : 'Your session has expired. Please log in again.';
    }
    if (statusCode >= 500) {
      return 'Something went wrong on our side. Please try again shortly.';
    }
    return message;
  }

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, code: $code, message: $message)';
}

/// Converts any error into a message suitable for a snackbar or error card.
String friendlyError(Object error) {
  if (error is ApiException) return error.userMessage;
  return 'Something went wrong. Please try again.';
}

enum AuthType {
  none,

  /// Required token; a 401 means the session is gone.
  bearer,

  /// Token attached when available so the server can personalise the
  /// response (`is_joined`, `is_user_territory`, ...). Never required, and a
  /// rejected token doesn't end the session.
  optional,
}

class ApiClient {
  final http.Client _httpClient;
  final TokenStore _tokenStore;
  final String? _customBaseUrl;
  final Duration timeout;

  /// One connection pool for the whole app: services are created per screen,
  /// and a client each would mean a fresh TCP/TLS handshake every time.
  static final http.Client _sharedHttpClient = http.Client();

  /// Invoked when an authenticated request is rejected with HTTP 401, so the
  /// app can clear the session and return to the login screen.
  static void Function()? onUnauthorized;

  ApiClient({
    http.Client? httpClient,
    http.Client? client,
    TokenStore? tokenStore,
    String? baseUrl,
    this.timeout = const Duration(seconds: 25),
  })  : _httpClient = client ?? httpClient ?? _sharedHttpClient,
        _tokenStore = tokenStore ?? ApiConfig.tokenStore,
        _customBaseUrl = baseUrl;

  TokenStore get tokenStore => _tokenStore;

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
    final basePath = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    final appendPath =
        resolvedPath.startsWith('/') ? resolvedPath : '/$resolvedPath';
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
  }) {
    return _send(
      path,
      queryParameters: queryParameters,
      headers: headers,
      auth: authenticated ? AuthType.bearer : auth,
      request: (uri, h) => _httpClient.get(uri, headers: h),
    );
  }

  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) {
    final payload = body != null ? jsonEncode(body) : null;
    return _send(
      path,
      queryParameters: queryParameters,
      headers: headers,
      auth: authenticated ? AuthType.bearer : auth,
      request: (uri, h) => _httpClient.post(uri, headers: h, body: payload),
    );
  }

  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) {
    final payload = body != null ? jsonEncode(body) : null;
    return _send(
      path,
      queryParameters: queryParameters,
      headers: headers,
      auth: authenticated ? AuthType.bearer : auth,
      request: (uri, h) => _httpClient.put(uri, headers: h, body: payload),
    );
  }

  Future<dynamic> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    AuthType auth = AuthType.none,
    bool authenticated = false,
  }) {
    return _send(
      path,
      queryParameters: queryParameters,
      headers: headers,
      auth: authenticated ? AuthType.bearer : auth,
      request: (uri, h) => _httpClient.delete(uri, headers: h),
    );
  }

  /// Uploads one file as `multipart/form-data` (e.g. a profile photo).
  Future<dynamic> postMultipart(
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
    required String contentType,
    AuthType auth = AuthType.bearer,
  }) {
    return _send(
      path,
      auth: auth,
      request: (uri, h) async {
        final req = http.MultipartRequest('POST', uri)
          ..headers.addAll(h..remove('Content-Type'))
          ..files.add(http.MultipartFile.fromBytes(
            field,
            bytes,
            filename: filename,
            contentType: MediaType.parse(contentType),
          ));
        return http.Response.fromStream(await _httpClient.send(req));
      },
    );
  }

  Future<dynamic> _send(
    String path, {
    required Future<http.Response> Function(Uri, Map<String, String>) request,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    required AuthType auth,
  }) async {
    final uri = buildUri(path, queryParameters);
    final finalHeaders = await _prepareHeaders(headers, auth);

    final http.Response response;
    try {
      response = await request(uri, finalHeaders).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 0,
        code: 'timeout',
        message: 'Request timed out',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        code: 'network_error',
        message: 'Network request failed: $e',
        rawBody: e.toString(),
      );
    }

    try {
      return _processResponse(response);
    } on ApiException catch (e) {
      if (e.isUnauthorized && auth == AuthType.bearer) {
        onUnauthorized?.call();
      }
      rethrow;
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

    if (auth == AuthType.optional) {
      final token = await _tokenStore.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    } else if (auth == AuthType.bearer) {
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
      final detail = decoded['detail'];
      if (detail != null) {
        message = _describeDetail(detail);
      } else if (decoded['message'] != null) {
        message = decoded['message'].toString();
      }
      if (decoded['code'] != null) {
        code = decoded['code'].toString();
      }
    } else if (decoded is String &&
        decoded.isNotEmpty &&
        decoded.length < 300) {
      message = decoded;
    }

    throw ApiException(
      statusCode: response.statusCode,
      code: code,
      message: message,
      rawBody: decoded,
    );
  }

  /// FastAPI returns either a string `detail` or, for validation errors, a
  /// list of `{loc, msg}` objects. Turn both into one readable sentence.
  static String _describeDetail(dynamic detail) {
    if (detail is List) {
      final parts = <String>[];
      for (final item in detail) {
        if (item is Map) {
          final loc = item['loc'];
          final field =
              loc is List && loc.isNotEmpty ? loc.last.toString() : null;
          final msg = item['msg']?.toString() ?? 'is invalid';
          parts.add(field != null && field != 'body'
              ? '${_humanizeField(field)}: ${_trimMsg(msg)}'
              : _trimMsg(msg));
        } else {
          parts.add(item.toString());
        }
      }
      return parts.isEmpty ? 'Invalid request' : parts.join('\n');
    }
    if (detail is Map && detail['msg'] != null) return detail['msg'].toString();
    return detail.toString();
  }

  static String _humanizeField(String field) {
    final words = field.replaceAll('_', ' ');
    return words.isEmpty ? field : words[0].toUpperCase() + words.substring(1);
  }

  static String _trimMsg(String msg) {
    // "value is not a valid email address: An email address must..." -> first clause
    final idx = msg.indexOf(': ');
    final base = idx > 0 ? msg.substring(0, idx) : msg;
    return base.isEmpty ? msg : base[0].toUpperCase() + base.substring(1);
  }
}
