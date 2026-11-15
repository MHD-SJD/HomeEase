import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

/// Custom exception thrown when an API call fails.cd
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.data,
  });

  @override
  String toString() =>
      'ApiException(statusCode: $statusCode, message: $message)';
}

/// Singleton HTTP Client wrapper for communicating with the REST API.
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  final http.Client _httpClient = http.Client();
  String? _authToken;

  String? get authToken => _authToken;
  bool get isAuthenticated => _authToken != null && _authToken!.isNotEmpty;

  /// Set the JWT Bearer token after login/signup.
  void setAuthToken(String? token) {
    _authToken = token;
  }

  /// Clear the JWT Bearer token on logout.
  void clearAuthToken() {
    _authToken = null;
  }

  /// Builds standard HTTP headers including Authorization if available.
  Map<String, String> _buildHeaders({Map<String, String>? extraHeaders}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }
    return headers;
  }

  /// Automatically authenticate as default demo provider if no session exists
  Future<void> ensureAuthenticated() async {
    if (isAuthenticated) return;
    try {
      final uri = _buildUri(ApiConfig.login);
      final response = await _httpClient.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': 'kasun.plumb@gmail.com',
          'password': 'password123',
        }),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final token = (decoded['token'] ??
                decoded['accessToken'] ??
                decoded['access_token'] ??
                decoded['data']?['token'])
            ?.toString();
        if (token != null && token.isNotEmpty) {
          _authToken = token;
        }
      }
    } catch (_) {}
  }

  Future<void> _checkAuthBeforeRequest(String endpoint) async {
    if (endpoint == ApiConfig.login || endpoint == ApiConfig.register) return;
    if (!isAuthenticated) {
      await ensureAuthenticated();
    }
  }
  /// Resolves an endpoint path against [ApiConfig.baseUrl].
  Uri _buildUri(String endpoint, [Map<String, dynamic>? queryParameters]) {
    final cleanBase = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final cleanEndpoint =
        endpoint.startsWith('/') ? endpoint : '/$endpoint';

    final uri = Uri.parse('$cleanBase$cleanEndpoint');
    if (queryParameters != null && queryParameters.isNotEmpty) {
      return uri.replace(
        queryParameters: queryParameters.map(
          (key, value) => MapEntry(key, value.toString()),
        ),
      );
    }
    return uri;
  }

  /// HTTP GET request
  Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    await _checkAuthBeforeRequest(endpoint);
    final uri = _buildUri(endpoint, queryParameters);
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders(extraHeaders: headers))
          .timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error: $e');
    }
  }

  /// HTTP POST request
  Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    await _checkAuthBeforeRequest(endpoint);
    final uri = _buildUri(endpoint);
    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(extraHeaders: headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error: $e');
    }
  }

  /// HTTP PUT request
  Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    await _checkAuthBeforeRequest(endpoint);
    final uri = _buildUri(endpoint);
    try {
      final response = await _httpClient
          .put(
            uri,
            headers: _buildHeaders(extraHeaders: headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error: $e');
    }
  }

  /// HTTP PATCH request
  Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    await _checkAuthBeforeRequest(endpoint);
    final uri = _buildUri(endpoint);
    try {
      final response = await _httpClient
          .patch(
            uri,
            headers: _buildHeaders(extraHeaders: headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error: $e');
    }
  }

  /// HTTP DELETE request
  Future<dynamic> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    await _checkAuthBeforeRequest(endpoint);
    final uri = _buildUri(endpoint);
    try {
      final response = await _httpClient
          .delete(
            uri,
            headers: _buildHeaders(extraHeaders: headers),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.timeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Network error: $e');
    }
  }

  /// Parses HTTP response JSON and throws [ApiException] for non-2xx status codes.
  dynamic _handleResponse(http.Response response) {
    dynamic decodedBody;
    if (response.body.isNotEmpty) {
      try {
        decodedBody = jsonDecode(response.body);
      } catch (_) {
        decodedBody = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decodedBody;
    }

    String errorMessage = 'Request failed with status ${response.statusCode}';
    if (decodedBody is Map<String, dynamic>) {
      errorMessage = (decodedBody['message'] ??
              decodedBody['error'] ??
              errorMessage)
          .toString();
    }

    throw ApiException(
      message: errorMessage,
      statusCode: response.statusCode,
      data: decodedBody,
    );
  }
}
