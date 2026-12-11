import 'package:equatable/equatable.dart';

class PaginatedResponse<T> extends Equatable {
  const PaginatedResponse({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<T> results;

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) fromJsonT,
  ) {
    final rawResults = json['results'] as List<dynamic>? ?? <dynamic>[];
    return PaginatedResponse<T>(
      count: json['count'] as int? ?? rawResults.length,
      next: json['next'] as String?,
      previous: json['previous'] as String?,
      results:
          rawResults.whereType<Map<String, dynamic>>().map(fromJsonT).toList(),
    );
  }

  @override
  List<Object?> get props => [count, next, previous, results];
}
