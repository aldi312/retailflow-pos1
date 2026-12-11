import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/core_providers.dart';
import '../domain/category.dart';

class CategoryController extends AsyncNotifier<List<Category>> {
  String _search = '';

  @override
  Future<List<Category>> build() async {
    ref.watch(activeStoreIdProvider);
    return ref.read(categoryRepositoryProvider).fetchCategories();
  }

  Future<void> search(String query) async {
    _search = query;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () =>
          ref.read(categoryRepositoryProvider).fetchCategories(search: _search),
    );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () =>
          ref.read(categoryRepositoryProvider).fetchCategories(search: _search),
    );
  }

  Future<void> createCategory({
    required String name,
    String description = '',
  }) async {
    await ref
        .read(categoryRepositoryProvider)
        .createCategory(name: name, description: description);
    await refresh();
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    String description = '',
  }) async {
    await ref
        .read(categoryRepositoryProvider)
        .updateCategory(id: id, name: name, description: description);
    await refresh();
  }

  Future<void> deleteCategory(String id) async {
    await ref.read(categoryRepositoryProvider).deleteCategory(id);
    await refresh();
  }
}

final categoryControllerProvider =
    AsyncNotifierProvider<CategoryController, List<Category>>(
  CategoryController.new,
);
