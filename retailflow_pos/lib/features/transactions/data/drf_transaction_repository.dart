import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';

class DrfTransactionRepository implements TransactionRepository {
  DrfTransactionRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<TransactionRecord>> fetchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    PaymentStatus? status,
  }) {
    return _apiClient.getPaginated<TransactionRecord>(
      ApiEndpoints.transactions,
      queryParameters: {
        if (startDate != null)
          'start_date': startDate.toIso8601String().split('T').first,
        if (endDate != null)
          'end_date': endDate.toIso8601String().split('T').first,
        if (status != null) 'payment_status': status.apiValue,
      },
      parser: TransactionRecord.fromJson,
    );
  }

  @override
  Future<TransactionRecord> fetchTransactionById(String id) {
    return _apiClient.get<TransactionRecord>(
      ApiEndpoints.transactionById(id),
      parser: (data) =>
          TransactionRecord.fromJson(data as Map<String, dynamic>),
    );
  }
}
