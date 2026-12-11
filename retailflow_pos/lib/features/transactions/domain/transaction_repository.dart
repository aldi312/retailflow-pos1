import 'transaction.dart';

abstract class TransactionRepository {
  Future<List<TransactionRecord>> fetchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    PaymentStatus? status,
  });

  Future<TransactionRecord> fetchTransactionById(String id);
}
