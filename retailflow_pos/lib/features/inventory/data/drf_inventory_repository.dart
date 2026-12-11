import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/inventory_models.dart';
import '../domain/inventory_repository.dart';

class DrfInventoryRepository implements InventoryRepository {
  DrfInventoryRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<InventoryItem>> fetchInventory({
    String? search,
    bool lowStockOnly = false,
  }) {
    return _apiClient.getPaginated<InventoryItem>(
      ApiEndpoints.inventory,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (lowStockOnly) 'low_stock_only': true,
      },
      parser: InventoryItem.fromJson,
    );
  }

  @override
  Future<List<StockMovement>> fetchMovements() {
    return _apiClient.getPaginated<StockMovement>(
      ApiEndpoints.inventoryMovements,
      parser: StockMovement.fromJson,
    );
  }

  @override
  Future<void> submitAdjustment(StockAdjustmentInput input) {
    return _apiClient.post<void>(
      ApiEndpoints.inventoryAdjustments,
      data: input.toPayload(),
      parser: (_) {},
    );
  }
}
