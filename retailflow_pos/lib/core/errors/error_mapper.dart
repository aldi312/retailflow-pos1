import 'package:dio/dio.dart';

import 'app_failure.dart';

class ErrorMapper {
  ErrorMapper._();

  static AppFailure mapException(Object error) {
    if (error is AppFailure) return error;

    if (error is DioException) {
      if (error.error is AppFailure) {
        return error.error! as AppFailure;
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.transformTimeout:
          return const TimeoutFailure();
        case DioExceptionType.connectionError:
          return const NetworkFailure();
        case DioExceptionType.badResponse:
          return _mapStatusCode(
            error.response?.statusCode,
            error.response?.data,
          );
        case DioExceptionType.cancel:
          return const UnknownFailure('Request was cancelled.');
        case DioExceptionType.badCertificate:
          return const NetworkFailure(
            'The API TLS certificate could not be verified.',
          );
        case DioExceptionType.unknown:
          return NetworkFailure(
            'The request failed before an HTTP response (${error.type}). Check browser DevTools for CORS or network details.',
          );
      }
    }

    return UnknownFailure(error.toString());
  }

  static AppFailure _mapStatusCode(int? statusCode, dynamic data) {
    final parsed = _extractDrfMessage(data);

    switch (statusCode) {
      case 400:
      case 422:
        return ValidationFailure(
          parsed.message ?? 'Please review the submitted details.',
          fieldErrors: parsed.fieldErrors,
        );
      case 401:
        return UnauthorizedFailure(
          parsed.message ?? 'Invalid credentials or expired session.',
        );
      case 403:
        return ForbiddenFailure(
          parsed.message ?? 'You do not have permission for this action.',
        );
      case 404:
        return NotFoundFailure(
          parsed.message ?? 'Requested record could not be found.',
        );
      case 409:
        return ConflictFailure(
          parsed.message ?? 'Conflict detected (e.g., insufficient stock).',
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ServerFailure(
            parsed.message ?? 'Server error ($statusCode).',
            statusCode,
          );
        }
        return UnknownFailure(
          parsed.message ?? 'Request failed ($statusCode).',
        );
    }
  }

  static ({String? message, Map<String, String> fieldErrors})
      _extractDrfMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final fieldErrors = <String, String>{};
      String? primary;

      if (data['detail'] is String) {
        primary = data['detail'] as String;
      } else if (data['non_field_errors'] is List &&
          (data['non_field_errors'] as List).isNotEmpty) {
        primary = (data['non_field_errors'] as List).first.toString();
      }

      for (final entry in data.entries) {
        if (entry.key == 'detail' || entry.key == 'non_field_errors') continue;
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          fieldErrors[entry.key] = value.first.toString();
          primary ??= '${entry.key}: ${value.first}';
        } else if (value is String) {
          fieldErrors[entry.key] = value;
          primary ??= value;
        }
      }

      return (message: primary, fieldErrors: fieldErrors);
    }

    if (data is String && data.isNotEmpty) {
      return (message: data, fieldErrors: const {});
    }

    return (message: null, fieldErrors: const {});
  }
}
