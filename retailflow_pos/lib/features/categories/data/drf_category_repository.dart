import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

class DrfCategoryRepository implements CategoryRepository {
  DrfCategoryRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<Category>> fetchCategories({String? search}) async {
    return _apiClient.getPaginated<Category>(
      ApiEndpoints.categories,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      parser: Category.fromJson,
    );
  }

  @override
  Future<Category> createCategory({
    required String name,
    String description = '',
  }) async {
    return _apiClient.post<Category>(
      ApiEndpoints.categories,
      data: {'name': name.trim(), 'description': description.trim()},
      parser: (data) => Category.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<Category> updateCategory({
    required String id,
    required String name,
    String description = '',
  }) async {
    return _apiClient.put<Category>(
      ApiEndpoints.categoryById(id),
      data: {'name': name.trim(), 'description': description.trim()},
      parser: (data) => Category.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _apiClient.delete(ApiEndpoints.categoryById(id));
  }
}
