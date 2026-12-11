import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../../products/application/product_controller.dart';
import '../domain/inventory_models.dart';

class InventoryState {
  const InventoryState({
    required this.items,
    required this.movements,
    this.search = '',
    this.lowStockOnly = false,
  });

  final List<InventoryItem> items;
  final List<StockMovement> movements;
  final String search;
  final bool lowStockOnly;
}

class InventoryController extends AsyncNotifier<InventoryState> {
  String _search = '';
  bool _lowStockOnly = false;

  @override
  Future<InventoryState> build() async {
    ref.watch(activeStoreIdProvider);
    return _load();
  }

  Future<InventoryState> _load() async {
    final repo = ref.read(inventoryRepositoryProvider);
    final results = await Future.wait([
      repo.fetchInventory(search: _search, lowStockOnly: _lowStockOnly),
      repo.fetchMovements(),
    ]);
    return InventoryState(
      items: results[0] as List<InventoryItem>,
      movements: results[1] as List<StockMovement>,
      search: _search,
      lowStockOnly: _lowStockOnly,
    );
  }

  Future<void> filter({String? search, bool? lowStockOnly}) async {
    if (search != null) _search = search;
    if (lowStockOnly != null) _lowStockOnly = lowStockOnly;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> adjustStock(StockAdjustmentInput input) async {
    await ref.read(inventoryRepositoryProvider).submitAdjustment(input);
    await refresh();
    await ref.read(productListControllerProvider.notifier).refresh();
  }
}

final inventoryControllerProvider =
    AsyncNotifierProvider<InventoryController, InventoryState>(
  InventoryController.new,
);
