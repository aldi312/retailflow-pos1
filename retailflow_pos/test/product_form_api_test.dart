import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:retailflow_pos/app/config/app_config.dart';
import 'package:retailflow_pos/app/router/route_paths.dart';
import 'package:retailflow_pos/features/categories/domain/category.dart';
import 'package:retailflow_pos/features/categories/domain/category_repository.dart';
import 'package:retailflow_pos/features/products/domain/product.dart';
import 'package:retailflow_pos/features/products/domain/product_repository.dart';
import 'package:retailflow_pos/features/products/presentation/product_form_screen.dart';
import 'package:retailflow_pos/shared/providers/core_providers.dart';
import 'package:retailflow_pos/shared/providers/repository_providers.dart';

void main() {
  testWidgets('API mode creates a product without parsing hidden cost price', (
    tester,
  ) async {
    final categories = _TestCategoryRepository();
    final products = _TestProductRepository();
    final router = GoRouter(
      initialLocation: RoutePaths.productCreate,
      routes: [
        GoRoute(
          path: RoutePaths.productCreate,
          builder: (context, state) => const ProductFormScreen(),
        ),
        GoRoute(
          path: RoutePaths.products,
          builder: (context, state) => const Scaffold(body: Text('Products')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(
              apiBaseUrl: 'http://127.0.0.1:8000',
              useMockData: false,
              environmentName: 'test',
            ),
          ),
          activeStoreIdProvider.overrideWith((ref) => 'store-1'),
          categoryRepositoryProvider.overrideWith((ref) => categories),
          productRepositoryProvider.overrideWith((ref) => products),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Tea');
    await tester.enterText(fields.at(1), 'TEA-1');
    await tester.enterText(fields.at(2), '12500.00');
    await tester.ensureVisible(find.text('Create Product'));
    await tester.tap(find.text('Create Product'));
    await tester.pumpAndSettle();

    expect(products.createdInput, isNotNull);
    expect(products.createdInput!.costPrice, 0);
    expect(find.text('Products'), findsOneWidget);
  });
}

class _TestCategoryRepository implements CategoryRepository {
  static const category = Category(id: 'category-1', name: 'Beverages');

  @override
  Future<List<Category>> fetchCategories({String? search}) async =>
      const [category];

  @override
  Future<Category> createCategory({
    required String name,
    String description = '',
  }) =>
      throw UnimplementedError();

  @override
  Future<Category> updateCategory({
    required String id,
    required String name,
    String description = '',
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteCategory(String id) => throw UnimplementedError();
}

class _TestProductRepository implements ProductRepository {
  ProductInput? createdInput;
  final _products = <Product>[];

  @override
  Future<List<Product>> fetchProducts(
          {String? search, String? categoryId}) async =>
      _products;

  @override
  Future<Product> fetchProductById(String id) async =>
      _products.firstWhere((product) => product.id == id);

  @override
  Future<Product> createProduct(ProductInput input) async {
    createdInput = input;
    final product = Product(
      id: 'product-1',
      name: input.name,
      sku: input.sku,
      categoryId: input.categoryId,
      categoryName: input.categoryName,
      sellingPrice: input.sellingPrice,
      costPrice: input.costPrice,
      stockQuantity: input.stockQuantity,
      status: input.status,
    );
    _products.add(product);
    return product;
  }

  @override
  Future<Product> updateProduct(String id, ProductInput input) =>
      throw UnimplementedError();

  @override
  Future<Product> uploadProductImage(
    String id,
    Uint8List bytes,
    String filename,
  ) =>
      throw UnimplementedError();

  @override
  Future<Product> deleteProductImage(String id) => throw UnimplementedError();

  @override
  Future<void> deleteProduct(String id) => throw UnimplementedError();
}
