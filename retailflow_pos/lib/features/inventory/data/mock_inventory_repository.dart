import '../../../core/errors/app_failure.dart';
import '../../products/data/mock_product_repository.dart';
import '../domain/inventory_models.dart';
import '../domain/inventory_repository.dart';

class MockInventoryRepository implements InventoryRepository {
  MockInventoryRepository({required MockProductRepository productRepository})
      : _productRepository = productRepository;

  final MockProductRepository _productRepository;

  final List<StockMovement> _movements = [
    StockMovement(
      id: 'mov-1',
      productId: 'prod-101',
      productName: 'Artisan Arabica Coffee Beans (250g)',
      sku: 'BEV-001',
      type: StockAdjustmentType.stockIn,
      quantityDelta: 24,
      resultingStock: 42,
      reason: 'Supplier restock PO-2026-118',
      performedBy: 'Nadia Patel',
      createdAt: DateTime.now().subtract(const Duration(hours: 6)),
    ),
    StockMovement(
      id: 'mov-2',
      productId: 'prod-502',
      productName: 'Recycled Paper Towel 4-Pack',
      sku: 'HOU-002',
      type: StockAdjustmentType.stockOut,
      quantityDelta: -4,
      resultingStock: 0,
      reason: 'Damaged packaging write-off',
      performedBy: 'Elena Vance',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    StockMovement(
      id: 'mov-3',
      productId: 'prod-102',
      productName: 'Cold Brew Iced Coffee Bottle 330ml',
      sku: 'BEV-002',
      type: StockAdjustmentType.stockOut,
      quantityDelta: -6,
      resultingStock: 8,
      reason: 'POS Sales Batch #41',
      performedBy: 'Marcus Chen',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  Future<List<InventoryItem>> fetchInventory({
    String? search,
    bool lowStockOnly = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final q = search?.trim().toLowerCase() ?? '';
    return _productRepository.currentCatalog
        .map(
      (p) => InventoryItem(
        productId: p.id,
        productName: p.name,
        sku: p.sku,
        categoryName: p.categoryName,
        currentStock: p.stockQuantity,
        lowStockThreshold: p.lowStockThreshold,
      ),
    )
        .where((item) {
      final matchesLow = !lowStockOnly || item.isLowStock;
      final matchesSearch = q.isEmpty ||
          item.productName.toLowerCase().contains(q) ||
          item.sku.toLowerCase().contains(q);
      return matchesLow && matchesSearch;
    }).toList();
  }

  @override
  Future<List<StockMovement>> fetchMovements() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return List.unmodifiable(_movements);
  }

  @override
  Future<void> submitAdjustment(StockAdjustmentInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final product = await _productRepository.fetchProductById(input.productId);
    final delta = input.type == StockAdjustmentType.stockIn
        ? input.quantity
        : -input.quantity;

    if (product.stockQuantity + delta < 0) {
      throw const ConflictFailure(
        'Cannot deduct more stock than currently available.',
      );
    }

    _productRepository.adjustStockLocally(input.productId, delta);
    final updated = await _productRepository.fetchProductById(input.productId);

    _movements.insert(
      0,
      StockMovement(
        id: 'mov-${DateTime.now().millisecondsSinceEpoch}',
        productId: updated.id,
        productName: updated.name,
        sku: updated.sku,
        type: input.type,
        quantityDelta: delta,
        resultingStock: updated.stockQuantity,
        reason: input.reason.trim(),
        performedBy: 'Demo Staff',
        createdAt: DateTime.now(),
      ),
    );
  }
}
