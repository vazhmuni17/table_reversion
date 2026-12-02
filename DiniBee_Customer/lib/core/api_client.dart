import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app.dart';
import 'app_routes.dart';

class ApiClient {
  static const _accessTokenKey = 'bookeat_customer_jwt';
  static const _refreshTokenKey = 'bookeat_customer_refresh_token';
  static final ApiClient _instance = ApiClient._internal();
  late final Dio dio;
  Future<String?>? _refreshing;

  factory ApiClient() => _instance;

  ApiClient._internal() {
    dio = Dio(BaseOptions(
      baseUrl: _getBaseUrl(),
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!_isPublicAuth(options.path)) {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString(_accessTokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        } else {
          options.headers.remove('Authorization');
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final request = error.requestOptions;
        final is401 = error.response?.statusCode == 401;
        final alreadyRetried = request.extra['bookeatRetried'] == true;
        if (is401 && !_isPublicAuth(request.path) && !alreadyRetried) {
          final prefs = await SharedPreferences.getInstance();
          final hadToken = (prefs.getString(_accessTokenKey)?.isNotEmpty ?? false) ||
              (prefs.getString(_refreshTokenKey)?.isNotEmpty ?? false);
          if (!hadToken) {
            // User was not logged in. Do not redirect to login or clear non-existent session.
            return handler.next(error);
          }
          final token = await _refreshAccessToken();
          if (token != null) {
            request.extra['bookeatRetried'] = true;
            request.headers['Authorization'] = 'Bearer $token';
            try {
              final response = await dio.fetch<dynamic>(request);
              return handler.resolve(response);
            } on DioException catch (retryError) {
              return handler.next(retryError);
            }
          }
          await _clearSessionAndGoToLogin();
        }
        handler.next(error);
      },
    ));

    if (kDebugMode) {
      dio.interceptors.add(LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ));
    }
  }

  Future<String?> _refreshAccessToken() async {
    final existing = _refreshing;
    if (existing != null) return existing;

    final future = _performRefresh();
    _refreshing = future;
    try {
      return await future;
    } finally {
      _refreshing = null;
    }
  }

  Future<String?> _performRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString(_refreshTokenKey);
      if (refreshToken == null || refreshToken.isEmpty) return null;

      final refreshDio = Dio(BaseOptions(
        baseUrl: _getBaseUrl(),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
      ));
      final response = await refreshDio.post(
        '/auth/refresh-token',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data is Map ? response.data['data'] : null;
      final accessToken = data is Map ? data['accessToken']?.toString() : null;
      final rotatedRefresh = data is Map ? data['refreshToken']?.toString() : null;
      if (accessToken == null || accessToken.isEmpty) return null;

      await prefs.setString(_accessTokenKey, accessToken);
      if (rotatedRefresh != null && rotatedRefresh.isNotEmpty) {
        await prefs.setString(_refreshTokenKey, rotatedRefresh);
      }
      return accessToken;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearSessionAndGoToLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    globalNavigatorKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  static bool _isPublicAuth(String path) {
    return path.endsWith('/auth/login') ||
        path.endsWith('/auth/google') ||
        path.endsWith('/auth/apple') ||
        path.endsWith('/auth/register/customer') ||
        path.endsWith('/auth/mobile-otp/send') ||
        path.endsWith('/auth/mobile-otp/verify') ||
        path.endsWith('/auth/refresh-token') ||
        path.endsWith('/auth/forgot-password') ||
        path.endsWith('/auth/reset-password');
  }

  static String _getBaseUrl() {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    return 'http://localhost:8080/api/v1';
  }
}
