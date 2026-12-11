import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/transaction.dart';

class TransactionListController extends AsyncNotifier<List<TransactionRecord>> {
  DateTime? _startDate;
  DateTime? _endDate;
  PaymentStatus? _status;

  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  PaymentStatus? get selectedStatus => _status;

  @override
  Future<List<TransactionRecord>> build() async {
    ref.watch(activeStoreIdProvider);
    return ref.read(transactionRepositoryProvider).fetchTransactions();
  }

  Future<void> filter({
    DateTime? startDate,
    DateTime? endDate,
    bool clearDates = false,
    PaymentStatus? status,
    bool clearStatus = false,
  }) async {
    if (clearDates) {
      _startDate = null;
      _endDate = null;
    } else {
      if (startDate != null) _startDate = startDate;
      if (endDate != null) _endDate = endDate;
    }

    if (clearStatus) {
      _status = null;
    } else if (status != null) {
      _status = status;
    }

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).fetchTransactions(
            startDate: _startDate,
            endDate: _endDate,
            status: _status,
          ),
    );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(transactionRepositoryProvider).fetchTransactions(
            startDate: _startDate,
            endDate: _endDate,
            status: _status,
          ),
    );
  }
}

final transactionListControllerProvider =
    AsyncNotifierProvider<TransactionListController, List<TransactionRecord>>(
  TransactionListController.new,
);

final transactionDetailProvider =
    FutureProvider.family<TransactionRecord, String>(
  (ref, id) {
    ref.watch(activeStoreIdProvider);
    return ref.read(transactionRepositoryProvider).fetchTransactionById(id);
  },
);
