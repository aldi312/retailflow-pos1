import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/product.dart';

class ProductListController extends AsyncNotifier<List<Product>> {
  String _search = '';
  String? _categoryId;

  String? get selectedCategoryId => _categoryId;

  @override
  Future<List<Product>> build() async {
    ref.watch(activeStoreIdProvider);
    return ref.read(productRepositoryProvider).fetchProducts();
  }

  Future<void> filter({
    String? search,
    String? categoryId,
    bool clearCategory = false,
  }) async {
    if (search != null) _search = search;
    if (clearCategory) {
      _categoryId = null;
    } else if (categoryId != null) {
      _categoryId = categoryId;
    }
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(productRepositoryProvider)
          .fetchProducts(search: _search, categoryId: _categoryId),
    );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(productRepositoryProvider)
          .fetchProducts(search: _search, categoryId: _categoryId),
    );
  }

  Future<Product> createProduct(ProductInput input) async {
    final created =
        await ref.read(productRepositoryProvider).createProduct(input);
    await refresh();
    return created;
  }

  Future<Product> updateProduct(String id, ProductInput input) async {
    final updated =
        await ref.read(productRepositoryProvider).updateProduct(id, input);
    await refresh();
    return updated;
  }

  Future<Product> uploadProductImage(
    String id,
    Uint8List bytes,
    String filename,
  ) async {
    final updated = await ref
        .read(productRepositoryProvider)
        .uploadProductImage(id, bytes, filename);
    await refresh();
    return updated;
  }

  Future<Product> deleteProductImage(String id) async {
    final updated =
        await ref.read(productRepositoryProvider).deleteProductImage(id);
    await refresh();
    return updated;
  }

  Future<void> deleteProduct(String id) async {
    await ref.read(productRepositoryProvider).deleteProduct(id);
    await refresh();
  }
}

final productListControllerProvider =
    AsyncNotifierProvider<ProductListController, List<Product>>(
  ProductListController.new,
);

final productDetailProvider = FutureProvider.family<Product, String>(
  (ref, id) {
    ref.watch(activeStoreIdProvider);
    return ref.read(productRepositoryProvider).fetchProductById(id);
  },
);
