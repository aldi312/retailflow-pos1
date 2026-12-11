import 'inventory_models.dart';

abstract class InventoryRepository {
  Future<List<InventoryItem>> fetchInventory({
    String? search,
    bool lowStockOnly = false,
  });

  Future<List<StockMovement>> fetchMovements();

  Future<void> submitAdjustment(StockAdjustmentInput input);
}
