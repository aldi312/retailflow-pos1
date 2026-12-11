import 'dart:typed_data';

import '../../../core/errors/app_failure.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';

class MockProductRepository implements ProductRepository {
  final List<Product> _products = [
    const Product(
      id: 'prod-101',
      name: 'Artisan Arabica Coffee Beans (250g)',
      sku: 'BEV-001',
      barcode: '8901234500011',
      categoryId: 'cat-1',
      categoryName: 'Beverages',
      sellingPrice: 14.50,
      costPrice: 7.80,
      stockQuantity: 42,
      lowStockThreshold: 12,
      description: 'Medium-roast whole coffee beans packaged in valve pouch.',
    ),
    const Product(
      id: 'prod-102',
      name: 'Cold Brew Iced Coffee Bottle 330ml',
      sku: 'BEV-002',
      barcode: '8901234500028',
      categoryId: 'cat-1',
      categoryName: 'Beverages',
      sellingPrice: 4.25,
      costPrice: 1.90,
      stockQuantity: 8,
      lowStockThreshold: 15,
      description: 'Ready-to-drink unsweetened cold brew bottle.',
    ),
    const Product(
      id: 'prod-103',
      name: 'Organic Green Tea Pack (20 bags)',
      sku: 'BEV-003',
      barcode: '8901234500035',
      categoryId: 'cat-1',
      categoryName: 'Beverages',
      sellingPrice: 6.75,
      costPrice: 3.10,
      stockQuantity: 28,
      lowStockThreshold: 10,
    ),
    const Product(
      id: 'prod-104',
      name: 'Sparkling Mineral Water 500ml',
      sku: 'BEV-004',
      barcode: '8901234500042',
      categoryId: 'cat-1',
      categoryName: 'Beverages',
      sellingPrice: 2.20,
      costPrice: 0.85,
      stockQuantity: 96,
      lowStockThreshold: 24,
    ),
    const Product(
      id: 'prod-201',
      name: 'Butter Croissant',
      sku: 'BAK-001',
      barcode: '8901234500059',
      categoryId: 'cat-2',
      categoryName: 'Bakery & Snacks',
      sellingPrice: 3.50,
      costPrice: 1.40,
      stockQuantity: 18,
      lowStockThreshold: 10,
    ),
    const Product(
      id: 'prod-202',
      name: 'Sea Salt Kettle Potato Chips 150g',
      sku: 'BAK-002',
      barcode: '8901234500066',
      categoryId: 'cat-2',
      categoryName: 'Bakery & Snacks',
      sellingPrice: 3.90,
      costPrice: 1.85,
      stockQuantity: 6,
      lowStockThreshold: 12,
    ),
    const Product(
      id: 'prod-203',
      name: 'Dark Chocolate Oat Cookie Box',
      sku: 'BAK-003',
      barcode: '8901234500073',
      categoryId: 'cat-2',
      categoryName: 'Bakery & Snacks',
      sellingPrice: 5.50,
      costPrice: 2.60,
      stockQuantity: 24,
      lowStockThreshold: 8,
    ),
    const Product(
      id: 'prod-301',
      name: 'Extra Virgin Olive Oil 500ml',
      sku: 'PAN-001',
      barcode: '8901234500080',
      categoryId: 'cat-3',
      categoryName: 'Pantry & Grocery',
      sellingPrice: 16.90,
      costPrice: 9.50,
      stockQuantity: 15,
      lowStockThreshold: 8,
    ),
    const Product(
      id: 'prod-302',
      name: 'Jasmine Rice 2kg Bag',
      sku: 'PAN-002',
      barcode: '8901234500097',
      categoryId: 'cat-3',
      categoryName: 'Pantry & Grocery',
      sellingPrice: 8.40,
      costPrice: 4.80,
      stockQuantity: 31,
      lowStockThreshold: 10,
    ),
    const Product(
      id: 'prod-303',
      name: 'Whole Milk Carton 1L',
      sku: 'PAN-003',
      barcode: '8901234500103',
      categoryId: 'cat-3',
      categoryName: 'Pantry & Grocery',
      sellingPrice: 3.20,
      costPrice: 1.75,
      stockQuantity: 5,
      lowStockThreshold: 12,
    ),
    const Product(
      id: 'prod-401',
      name: 'Essential Cotton Crewneck Tee (Navy, M)',
      sku: 'APP-001',
      barcode: '8901234500110',
      categoryId: 'cat-4',
      categoryName: 'Apparel & Basics',
      sellingPrice: 19.99,
      costPrice: 8.20,
      stockQuantity: 22,
      lowStockThreshold: 8,
    ),
    const Product(
      id: 'prod-402',
      name: 'Heavyweight Canvas Market Tote',
      sku: 'APP-002',
      barcode: '8901234500127',
      categoryId: 'cat-4',
      categoryName: 'Apparel & Basics',
      sellingPrice: 12.00,
      costPrice: 4.50,
      stockQuantity: 35,
      lowStockThreshold: 10,
    ),
    const Product(
      id: 'prod-501',
      name: 'Eco Dishwashing Liquid 750ml',
      sku: 'HOU-001',
      barcode: '8901234500134',
      categoryId: 'cat-5',
      categoryName: 'Household',
      sellingPrice: 4.95,
      costPrice: 2.15,
      stockQuantity: 19,
      lowStockThreshold: 10,
    ),
    const Product(
      id: 'prod-502',
      name: 'Recycled Paper Towel 4-Pack',
      sku: 'HOU-002',
      barcode: '8901234500141',
      categoryId: 'cat-5',
      categoryName: 'Household',
      sellingPrice: 7.25,
      costPrice: 3.60,
      stockQuantity: 0,
      lowStockThreshold: 8,
      status: ProductStatus.active,
    ),
  ];

  List<Product> get currentCatalog => List.unmodifiable(_products);

  void adjustStockLocally(String productId, int delta) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;
    final nextQty = (_products[index].stockQuantity + delta).clamp(0, 999999);
    _products[index] = _products[index].copyWith(stockQuantity: nextQty);
  }

  @override
  Future<List<Product>> fetchProducts({
    String? search,
    String? categoryId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final q = search?.trim().toLowerCase() ?? '';
    return _products.where((product) {
      final matchesCategory = categoryId == null ||
          categoryId.isEmpty ||
          product.categoryId == categoryId;
      final matchesSearch = q.isEmpty ||
          product.name.toLowerCase().contains(q) ||
          product.sku.toLowerCase().contains(q) ||
          product.barcode.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Future<Product> fetchProductById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final found = _products.cast<Product?>().firstWhere(
          (p) => p!.id == id,
          orElse: () => null,
        );
    if (found == null) throw const NotFoundFailure('Product not found.');
    return found;
  }

  @override
  Future<Product> createProduct(ProductInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 240));
    final created = Product(
      id: 'prod-${DateTime.now().millisecondsSinceEpoch}',
      name: input.name.trim(),
      sku: input.sku.trim(),
      barcode: input.barcode.trim(),
      categoryId: input.categoryId,
      categoryName: input.categoryName,
      sellingPrice: input.sellingPrice,
      costPrice: input.costPrice,
      stockQuantity: input.stockQuantity,
      lowStockThreshold: input.lowStockThreshold,
      status: input.status,
      description: input.description.trim(),
    );
    _products.insert(0, created);
    return created;
  }

  @override
  Future<Product> updateProduct(String id, ProductInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final index = _products.indexWhere((p) => p.id == id);
    if (index == -1) throw const NotFoundFailure('Product not found.');
    final updated = _products[index].copyWith(
      name: input.name.trim(),
      sku: input.sku.trim(),
      barcode: input.barcode.trim(),
      categoryId: input.categoryId,
      categoryName: input.categoryName,
      sellingPrice: input.sellingPrice,
      costPrice: input.costPrice,
      stockQuantity: input.stockQuantity,
      lowStockThreshold: input.lowStockThreshold,
      status: input.status,
      description: input.description.trim(),
    );
    _products[index] = updated;
    return updated;
  }

  @override
  Future<Product> uploadProductImage(
    String id,
    Uint8List bytes,
    String filename,
  ) =>
      throw const ValidationFailure(
        'Product image upload is available in API mode only.',
      );

  @override
  Future<Product> deleteProductImage(String id) =>
      throw const ValidationFailure(
        'Product image upload is available in API mode only.',
      );

  @override
  Future<void> deleteProduct(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    _products.removeWhere((p) => p.id == id);
  }
}
