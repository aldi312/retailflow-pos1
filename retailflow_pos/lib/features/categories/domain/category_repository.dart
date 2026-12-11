import 'category.dart';

abstract class CategoryRepository {
  Future<List<Category>> fetchCategories({String? search});
  Future<Category> createCategory({
    required String name,
    String description = '',
  });
  Future<Category> updateCategory({
    required String id,
    required String name,
    String description = '',
  });
  Future<void> deleteCategory(String id);
}
