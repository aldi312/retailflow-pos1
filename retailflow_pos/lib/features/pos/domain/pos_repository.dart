import '../../transactions/domain/transaction.dart';
import 'pos_models.dart';

abstract class PosRepository {
  Future<TransactionRecord> submitTransaction(CheckoutRequest request);
}
