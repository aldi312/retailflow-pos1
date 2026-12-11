import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retailflow_pos/core/errors/app_failure.dart';
import 'package:retailflow_pos/core/errors/error_mapper.dart';

void main() {
  const path = '/api/v1/auth/login/';

  test('maps network errors to a diagnostic connection message', () {
    final error = DioException(
      requestOptions: RequestOptions(path: path),
      type: DioExceptionType.connectionError,
    );

    final failure = ErrorMapper.mapException(error);

    expect(failure, isA<NetworkFailure>());
    expect(failure.message, contains('CORS'));
    expect(failure.message, contains('DevTools'));
  });

  test('maps timeouts separately from connection failures', () {
    final error = DioException(
      requestOptions: RequestOptions(path: path),
      type: DioExceptionType.connectionTimeout,
    );

    final failure = ErrorMapper.mapException(error);

    expect(failure, isA<TimeoutFailure>());
    expect(failure, isA<NetworkFailure>());
    expect(failure.message, contains('timed out'));
  });

  test('preserves HTTP authentication errors and server detail', () {
    final options = RequestOptions(path: path);
    final error = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 401,
        data: {'detail': 'No active account found with the given credentials'},
      ),
    );

    final failure = ErrorMapper.mapException(error);

    expect(failure, isA<UnauthorizedFailure>());
    expect(failure.message, contains('No active account'));
  });

  test('shows DRF field validation details clearly', () {
    final options = RequestOptions(path: path);
    final error = DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 400,
        data: {
          'sku': ['A product with this SKU already exists.'],
        },
      ),
    );

    final failure = ErrorMapper.mapException(error);

    expect(failure, isA<ValidationFailure>());
    expect(failure.message, 'sku: A product with this SKU already exists.');
    expect((failure as ValidationFailure).fieldErrors['sku'], contains('SKU'));
  });
}
