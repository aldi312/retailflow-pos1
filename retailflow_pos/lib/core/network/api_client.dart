import 'package:dio/dio.dart';

import '../../app/config/app_config.dart';
import '../errors/error_mapper.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient({
    required AppConfig config,
    required TokenStorage tokenStorage,
    required SessionExpiredCallback onSessionExpired,
    HttpClientAdapter? httpClientAdapter,
  }) : _dio = Dio(
          BaseOptions(
            baseUrl: config.apiBaseUrl,
            connectTimeout: Duration(seconds: config.connectTimeoutSeconds),
            receiveTimeout: Duration(seconds: config.receiveTimeoutSeconds),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }
    _dio.interceptors.add(
      AuthInterceptor(
        dio: _dio,
        tokenStorage: tokenStorage,
        onSessionExpired: onSessionExpired,
      ),
    );
  }

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<List<T>> getPaginated<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(Map<String, dynamic> data) parser,
  }) async {
    final results = <T>[];
    var page = 1;
    while (true) {
      final data = await get<dynamic>(
        path,
        queryParameters: {...?queryParameters, 'page': page},
        parser: (value) => value,
      );
      if (data is! Map<String, dynamic>) {
        if (data is List<dynamic>) {
          results.addAll(data.whereType<Map<String, dynamic>>().map(parser));
        }
        return results;
      }
      final rows = data['results'];
      if (rows is List<dynamic>) {
        results.addAll(rows.whereType<Map<String, dynamic>>().map(parser));
      }
      if (data['next'] == null || rows is! List<dynamic> || rows.isEmpty) {
        return results;
      }
      page += 1;
    }
  }

  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? headers,
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        options: headers != null ? Options(headers: headers) : null,
      );
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<T> postMultipart<T>(
    String path, {
    required FormData data,
    Map<String, dynamic>? headers,
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          headers: headers,
        ),
      );
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<T> put<T>(
    String path, {
    Object? data,
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.put<dynamic>(path, data: data);
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<T> patch<T>(
    String path, {
    Object? data,
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(path, data: data);
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<void> delete(String path) async {
    try {
      await _dio.delete<dynamic>(path);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }

  Future<T> deleteParsed<T>(
    String path, {
    required T Function(dynamic data) parser,
  }) async {
    try {
      final response = await _dio.delete<dynamic>(path);
      return parser(response.data);
    } catch (error) {
      throw ErrorMapper.mapException(error);
    }
  }
}
