import 'package:equatable/equatable.dart';

sealed class AppFailure extends Equatable implements Exception {
  const AppFailure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  List<Object?> get props => [message, statusCode];

  @override
  String toString() => message;
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([
    super.message =
        'No response from the API. Check the connection; in Flutter Web, CORS may block the request. Inspect browser DevTools.',
  ]);
}

class TimeoutFailure extends NetworkFailure {
  const TimeoutFailure([
    super.message =
        'The API request timed out. Check that Django is running and reachable.',
  ]);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure([
    super.message = 'Your session has expired. Please sign in again.',
  ]) : super(statusCode: 401);
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure([
    super.message = 'You do not have permission to perform this action.',
  ]) : super(statusCode: 403);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure([
    super.message = 'The requested resource was not found.',
  ]) : super(statusCode: 404);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {this.fieldErrors = const {}})
      : super(statusCode: 400);

  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, statusCode, fieldErrors];
}

class ConflictFailure extends AppFailure {
  const ConflictFailure([
    super.message = 'A stock or concurrency conflict occurred. Please refresh.',
  ]) : super(statusCode: 409);
}

class ServerFailure extends AppFailure {
  const ServerFailure([
    super.message = 'A server error occurred. Please try again shortly.',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'An unexpected error occurred.']);
}
