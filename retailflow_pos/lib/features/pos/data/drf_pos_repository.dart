import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/pos_models.dart';
import '../domain/pos_repository.dart';

class DrfPosRepository implements PosRepository {
  DrfPosRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<TransactionRecord> submitTransaction(CheckoutRequest request) {
    return _apiClient.post<TransactionRecord>(
      ApiEndpoints.transactions,
      data: request.toPayload(),
      headers: {'Idempotency-Key': request.idempotencyKey},
      parser: (data) =>
          TransactionRecord.fromJson(data as Map<String, dynamic>),
    );
  }
}
