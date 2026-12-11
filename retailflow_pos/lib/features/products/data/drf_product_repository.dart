import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/product.dart';
import '../domain/product_repository.dart';

class DrfProductRepository implements ProductRepository {
  DrfProductRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  @override
  Future<List<Product>> fetchProducts({
    String? search,
    String? categoryId,
  }) async {
    return _apiClient.getPaginated<Product>(
      ApiEndpoints.products,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,
      },
      parser: Product.fromJson,
    );
  }

  @override
  Future<Product> fetchProductById(String id) {
    return _apiClient.get<Product>(
      ApiEndpoints.productById(id),
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<Product> createProduct(ProductInput input) {
    if (input.stockQuantity != 0) {
      throw const ValidationFailure(
        'The Django product endpoint cannot create opening stock. Create the product with zero stock, then use Inventory to record a stock movement.',
      );
    }
    return _apiClient.post<Product>(
      ApiEndpoints.products,
      data: _catalogPayload(input),
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<Product> updateProduct(String id, ProductInput input) {
    return _apiClient.put<Product>(
      ApiEndpoints.productById(id),
      data: _catalogPayload(input),
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<Product> uploadProductImage(
    String id,
    Uint8List bytes,
    String filename,
  ) {
    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: filename),
    });
    return _apiClient.postMultipart<Product>(
      ApiEndpoints.productImage(id),
      data: formData,
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<Product> deleteProductImage(String id) {
    return _apiClient.deleteParsed<Product>(
      ApiEndpoints.productImage(id),
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  @override
  Future<void> deleteProduct(String id) {
    return _apiClient.delete(ApiEndpoints.productById(id));
  }

  Map<String, dynamic> _catalogPayload(ProductInput input) => {
        'name': input.name.trim(),
        'sku': input.sku.trim(),
        'category_id': input.categoryId,
        'selling_price': input.sellingPrice,
        'is_active': input.status == ProductStatus.active,
      };
}
