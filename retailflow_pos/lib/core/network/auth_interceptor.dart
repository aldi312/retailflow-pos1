import 'dart:async';

import 'package:dio/dio.dart';

import '../constants/api_endpoints.dart';
import 'token_storage.dart';

typedef SessionExpiredCallback = void Function();

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenStorage tokenStorage,
    required this.onSessionExpired,
  })  : _dio = dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final SessionExpiredCallback onSessionExpired;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isAuthEndpoint = options.path == ApiEndpoints.authLogin ||
        options.path == ApiEndpoints.authRefresh ||
        options.path == ApiEndpoints.authForgotPassword;

    if (!isAuthEndpoint) {
      final token = await _tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      final storeId = await _tokenStorage.getStoreId();
      if (storeId != null && storeId.isNotEmpty) {
        options.headers['X-Store-ID'] = storeId;
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final isRefreshCall = err.requestOptions.path == ApiEndpoints.authRefresh;
    final isLoginCall = err.requestOptions.path == ApiEndpoints.authLogin;
    final alreadyRetried = err.requestOptions.extra['_retried'] == true;

    if (statusCode == 401 &&
        !isRefreshCall &&
        !isLoginCall &&
        !alreadyRetried) {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _tokenStorage.clearTokens();
        onSessionExpired();
        handler.next(err);
        return;
      }

      try {
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: _dio.options.baseUrl,
            headers: {'Content-Type': 'application/json'},
          ),
        );
        refreshDio.httpClientAdapter = _dio.httpClientAdapter;

        final response = await refreshDio.post<Map<String, dynamic>>(
          ApiEndpoints.authRefresh,
          data: {'refresh': refreshToken},
        );

        final newAccess = response.data?['access'] as String?;
        final newRefresh =
            (response.data?['refresh'] as String?) ?? refreshToken;

        if (newAccess != null && newAccess.isNotEmpty) {
          await _tokenStorage.saveTokens(
            accessToken: newAccess,
            refreshToken: newRefresh,
          );

          final retryOptions = err.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newAccess';
          retryOptions.extra['_retried'] = true;

          final retriedResponse = await _dio.fetch<dynamic>(retryOptions);
          handler.resolve(retriedResponse);
          return;
        }
      } catch (_) {
        // Refresh failed; fall through to clear session.
      }

      await _tokenStorage.clearTokens();
      onSessionExpired();
    }

    handler.next(err);
  }
}
