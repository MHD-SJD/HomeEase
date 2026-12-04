import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiResponse<T> {
  final bool isSuccess;
  final int statusCode;
  final T? data;
  final String? errorMessage;

  ApiResponse({
    required this.isSuccess,
    required this.statusCode,
    this.data,
    this.errorMessage,
  });

  factory ApiResponse.success(T data, {int statusCode = 200}) => ApiResponse(
        isSuccess: true,
        statusCode: statusCode,
        data: data,
      );

  factory ApiResponse.failure(String message, {int statusCode = 500}) =>
      ApiResponse(
        isSuccess: false,
        statusCode: statusCode,
        errorMessage: message,
      );
}

class ApiClient {
  static final ApiClient instance = ApiClient._();
  ApiClient._() {
    _initFuture = init();
  }

  Future<void>? _initFuture;
  Future<void> ensureInitialized() async {
    _initFuture ??= init();
    await _initFuture;
  }

  static const String _kAccessTokenKey = 'homeease_access_token';
  static const String _kRefreshTokenKey = 'homeease_refresh_token';

  String _baseUrl = _defaultBaseUrl();
  String? _accessToken;
  String? _refreshToken;
  bool _isInitialized = false;

  static String _defaultBaseUrl() {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/v1';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:8000/api/v1';
      }
    } catch (_) {}
    return 'http://127.0.0.1:8000/api/v1';
  }

  String get baseUrl => _baseUrl;
  void setBaseUrl(String url) => _baseUrl = url;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _accessToken = prefs.getString(_kAccessTokenKey);
      _refreshToken = prefs.getString(_kRefreshTokenKey);
      _isInitialized = true;

      // Auto-connect with backend customer credentials if no token saved
      if (_accessToken == null || _accessToken!.isEmpty) {
        try {
          final res = await http.post(
            Uri.parse('$_baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': 'customer@homeease.lk',
              'password': 'password123',
            }),
          ).timeout(const Duration(seconds: 4));
          if (res.statusCode == 200) {
            final json = jsonDecode(res.body);
            if (json['access_token'] != null) {
              await setTokens(
                accessToken: json['access_token'].toString(),
                refreshToken: (json['refresh_token'] ?? '').toString(),
              );
              debugPrint('[ApiClient] Connected to backend session as customer@homeease.lk');
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('[ApiClient] Error loading cached tokens: $e');
    }
  }

  Future<void> setTokens({required String accessToken, required String refreshToken}) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccessTokenKey, accessToken);
      await prefs.setString(_kRefreshTokenKey, refreshToken);
    } catch (e) {
      debugPrint('[ApiClient] Error saving tokens: $e');
    }
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kAccessTokenKey);
      await prefs.remove(_kRefreshTokenKey);
    } catch (e) {
      debugPrint('[ApiClient] Error clearing tokens: $e');
    }
  }

  Map<String, String> _buildHeaders({bool authenticated = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated && _accessToken != null && _accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  /// Check whether the FastAPI backend is running and reachable
  Future<bool> checkHealth() async {
    try {
      final rootUrl = _baseUrl.replaceAll('/api/v1', '');
      final uri = Uri.parse('$rootUrl/health');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<ApiResponse<dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool authenticated = true,
  }) async {
    try {
      if (authenticated && !endpoint.startsWith('/auth/login')) {
        await ensureInitialized();
      }
      var fullUrl = '$_baseUrl$endpoint';
      if (queryParams != null && queryParams.isNotEmpty) {
        final query = Uri(queryParameters: queryParams).query;
        fullUrl += '?$query';
      }
      final uri = Uri.parse(fullUrl);
      final response = await http
          .get(uri, headers: _buildHeaders(authenticated: authenticated))
          .timeout(const Duration(seconds: 10));

      return _processResponse(response);
    } catch (e) {
      return ApiResponse.failure('Connection error: $e');
    }
  }

  Future<ApiResponse<dynamic>> post(
    String endpoint, {
    Object? body,
    bool authenticated = true,
  }) async {
    try {
      if (authenticated &&
          !endpoint.startsWith('/auth/login') &&
          !endpoint.startsWith('/auth/register')) {
        await ensureInitialized();
      }
      final uri = Uri.parse('$_baseUrl$endpoint');
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(authenticated: authenticated),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 12));

      return _processResponse(response);
    } catch (e) {
      return ApiResponse.failure('Connection error: $e');
    }
  }

  Future<ApiResponse<dynamic>> put(
    String endpoint, {
    Object? body,
    bool authenticated = true,
  }) async {
    try {
      if (authenticated) {
        await ensureInitialized();
      }
      final uri = Uri.parse('$_baseUrl$endpoint');
      final response = await http
          .put(
            uri,
            headers: _buildHeaders(authenticated: authenticated),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 12));

      return _processResponse(response);
    } catch (e) {
      return ApiResponse.failure('Connection error: $e');
    }
  }

  Future<ApiResponse<dynamic>> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool authenticated = true,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl$endpoint');
      final response = await http
          .patch(
            uri,
            headers: _buildHeaders(authenticated: authenticated),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 12));

      return _processResponse(response);
    } catch (e) {
      return ApiResponse.failure('Connection error: $e');
    }
  }

  Future<ApiResponse<dynamic>> delete(
    String endpoint, {
    bool authenticated = true,
  }) async {
    try {
      if (authenticated) {
        await ensureInitialized();
      }
      final uri = Uri.parse('$_baseUrl$endpoint');
      final response = await http
          .delete(uri, headers: _buildHeaders(authenticated: authenticated))
          .timeout(const Duration(seconds: 10));

      return _processResponse(response);
    } catch (e) {
      return ApiResponse.failure('Connection error: $e');
    }
  }

  ApiResponse<dynamic> _processResponse(http.Response res) {
    dynamic parsed;
    try {
      if (res.body.isNotEmpty) {
        parsed = jsonDecode(utf8.decode(res.bodyBytes));
      }
    } catch (_) {
      parsed = res.body;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse.success(parsed, statusCode: res.statusCode);
    }

    String errorMsg = 'HTTP ${res.statusCode}';
    if (parsed is Map) {
      if (parsed['detail'] != null) {
        final detail = parsed['detail'];
        if (detail is List && detail.isNotEmpty && detail.first is Map) {
          errorMsg = detail.first['msg']?.toString() ?? detail.toString();
        } else {
          errorMsg = detail.toString();
        }
      } else if (parsed['message'] != null) {
        errorMsg = parsed['message'].toString();
      }
    }
    return ApiResponse.failure(errorMsg, statusCode: res.statusCode);
  }
}
