import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../network/api_exception.dart';
import '../storage/token_storage.dart';

// ─── Timeout profiles ─────────────────────────────────────────────────────────
//
// STARTUP  – used by the /auth/me pre-flight in bootstrap.dart.
//            Must fail fast so the app opens even when offline.
//
// LOGIN    – used for login, register, and all data calls.
//            Next.js webpack dev mode compiles each route on first hit
//            (can take 20–30 s), THEN MongoDB Atlas cold connection adds 5–12 s.
//            We need enough headroom for the worst case: compile + DB cold start.
//
const Duration _startupConnect  = Duration(seconds: 10);
const Duration _startupReceive  = Duration(seconds: 10);

const Duration _loginConnect    = Duration(seconds: 45);
const Duration _loginReceive    = Duration(seconds: 60);
const Duration _loginSend       = Duration(seconds: 45);

class ApiClient {
  ApiClient({required TokenStorage tokenStorage, this.onUnauthenticated})
      : _tokenStorage = tokenStorage;

  final TokenStorage _tokenStorage;
  final VoidCallback? onUnauthenticated;
  Dio? _publicDio;
  Dio? _loginDio;
  Dio? _authDio;

  // ── Factory ────────────────────────────────────────────────────────────────

  /// [startup] = true  → 10 s fast-fail timeouts (bootstrap session restore).
  /// [authenticated]   → adds AuthInterceptor + RetryInterceptor.
  Dio create({bool authenticated = false, bool startup = false}) {
    final connect = startup ? _startupConnect : _loginConnect;
    final receive = startup ? _startupReceive : _loginReceive;
    final send    = startup ? _startupConnect : _loginSend;

    final options = BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: connect,
      receiveTimeout: receive,
      sendTimeout:    send,
      headers: const {'Content-Type': 'application/json'},
    );

    final dio = Dio(options);
    dio.interceptors.add(NetworkLoggerInterceptor());

    if (authenticated) {
      // RetryInterceptor only on authenticated requests — retrying the
      // startup /auth/me would cause a boot hang if the server is down.
      dio.interceptors.add(RetryInterceptor(dio: dio));
      dio.interceptors.add(AuthInterceptor(
        tokenStorage: _tokenStorage,
        dio: dio,
        onUnauthenticated: onUnauthenticated,
      ));
    }

    return dio;
  }

  // ── Cached instances ───────────────────────────────────────────────────────

  /// Public Dio with startup (fast-fail) timeouts.
  /// Used only by bootstrap.dart for the /auth/me session restore.
  Dio get startupDio => _publicDio ??= create(startup: true);

  /// Public Dio with login-appropriate (longer) timeouts.
  /// Used for login, register, token refresh (no Bearer header needed).
  Dio get loginDio => _loginDio ??= create();

  /// Authenticated Dio with long timeouts + AuthInterceptor + RetryInterceptor.
  Dio get authenticatedDio => _authDio ??= create(authenticated: true);

  // ── Legacy helper kept for repository_providers compatibility ──────────────
  Dio _client({required bool authenticated}) {
    if (authenticated) return authenticatedDio;
    return loginDio;
  }

  // ── HTTP verbs ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) async {
    try {
      final response = await _client(authenticated: authenticated)
          .get<Map<String, dynamic>>(
        _normalizePath(path),
        queryParameters: query,
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) async {
    try {
      final response = await _client(authenticated: authenticated)
          .post<Map<String, dynamic>>(
        _normalizePath(path),
        data: data,
        queryParameters: query,
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) async {
    try {
      final response = await _client(authenticated: authenticated)
          .put<Map<String, dynamic>>(
        _normalizePath(path),
        data: data,
        queryParameters: query,
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) async {
    try {
      final response = await _client(authenticated: authenticated)
          .delete<Map<String, dynamic>>(
        _normalizePath(path),
        data: data,
        queryParameters: query,
      );
      return _normalizeResponse(response);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _normalizePath(String path) {
    if (path.startsWith('http')) return path;
    if (path.startsWith('/')) return path;
    return '/$path';
  }

  Map<String, dynamic> _normalizeResponse(
      Response<Map<String, dynamic>> response) {
    final data = response.data;
    if (data == null) {
      throw ApiException('Empty response from server',
          statusCode: response.statusCode);
    }
    if (data['success'] == false) {
      final message =
          data['error']?['message'] ?? data['message'] ?? 'Request failed';
      throw ApiException(message, statusCode: response.statusCode);
    }
    return data;
  }
}

// ─── Auth Interceptor ─────────────────────────────────────────────────────────

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required TokenStorage tokenStorage,
    required Dio dio,
    this.onUnauthenticated,
  })  : _tokenStorage = tokenStorage,
        _dio = dio;

  final TokenStorage _tokenStorage;
  final Dio _dio;
  final VoidCallback? onUnauthenticated;
  bool _isRefreshing = false;

  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401 &&
        !err.requestOptions.path.contains('/auth/refresh')) {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        onUnauthenticated?.call();
        return handler.next(err);
      }

      if (!_isRefreshing) {
        _isRefreshing = true;
        try {
          final refreshDio = Dio(BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            connectTimeout: _loginConnect,
            receiveTimeout: _loginReceive,
          ));
          final res = await refreshDio.post(
            '/auth/refresh',
            data: {'refreshToken': refreshToken},
          );

          if (res.data != null && res.data['success'] == true) {
            final newAccessToken = res.data['data']['accessToken'] as String;
            final newRefreshToken = res.data['data']['refreshToken'] as String;
            await _tokenStorage.saveTokens(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
            );
            err.requestOptions.headers['Authorization'] =
                'Bearer $newAccessToken';
            final retryResponse = await _dio.fetch(err.requestOptions);
            _isRefreshing = false;
            return handler.resolve(retryResponse);
          }
        } catch (e) {
          _isRefreshing = false;
          await _tokenStorage.clearAll();
          onUnauthenticated?.call();
          return handler.next(err);
        }
        _isRefreshing = false;
      }
    }
    return handler.next(err);
  }
}

// ─── Retry Interceptor ────────────────────────────────────────────────────────

class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 800),
  }) : _dio = dio;

  final Dio _dio;
  final int maxRetries;
  final Duration retryDelay;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!_shouldRetry(err)) return handler.next(err);

    final requestOptions = err.requestOptions;
    final retries = (requestOptions.extra['retries'] as int?) ?? 0;

    if (retries >= maxRetries) return handler.next(err);

    requestOptions.extra['retries'] = retries + 1;

    if (kDebugMode) {
      debugPrint(
          '[HTTP] ↺ retry ${retries + 1}/$maxRetries ${requestOptions.uri}');
    }

    await Future<void>.delayed(retryDelay);

    try {
      final response = await _dio.fetch(requestOptions);
      return handler.resolve(response);
    } catch (e) {
      return handler.next(err);
    }
  }

  bool _shouldRetry(DioException err) {
    if (err.type != DioExceptionType.connectionError &&
        err.type != DioExceptionType.connectionTimeout &&
        err.type != DioExceptionType.receiveTimeout &&
        err.type != DioExceptionType.sendTimeout) {
      return false;
    }
    // Only retry GET/HEAD by default, or requests that explicitly opt in
    if (err.requestOptions.extra['retry'] == true) return true;
    final method = err.requestOptions.method.toUpperCase();
    return method == 'GET' || method == 'HEAD';
  }
}

// ─── Network Logger ───────────────────────────────────────────────────────────

class NetworkLoggerInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('[HTTP] ➜  ${options.method} ${options.uri}');
      if (options.data != null) {
        // Mask password field
        final body = Map<String, dynamic>.from(
            options.data is Map ? options.data as Map<String, dynamic> : {});
        if (body.containsKey('password')) body['password'] = '***';
        debugPrint('[HTTP]    body: $body');
      }
      debugPrint('[HTTP]    headers: ${options.headers}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
          '[HTTP] ✓  ${response.statusCode} ${response.requestOptions.uri}');
      debugPrint('[HTTP]    body: ${response.data}');
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final status = err.response?.statusCode;
      debugPrint(
          '[HTTP] ✗  ${err.type} ${status ?? '-'} ${err.requestOptions.uri}');
      debugPrint('[HTTP]    msg: ${err.message}');
      if (err.response?.data != null) {
        debugPrint('[HTTP]    body: ${err.response?.data}');
      }
    }
    handler.next(err);
  }
}
