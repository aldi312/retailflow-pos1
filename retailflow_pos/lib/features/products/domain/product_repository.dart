import 'dart:typed_data';

import 'product.dart';

abstract class ProductRepository {
  Future<List<Product>> fetchProducts({String? search, String? categoryId});

  Future<Product> fetchProductById(String id);

  Future<Product> createProduct(ProductInput input);

  Future<Product> updateProduct(String id, ProductInput input);

  Future<Product> uploadProductImage(
    String id,
    Uint8List bytes,
    String filename,
  );

  Future<Product> deleteProductImage(String id);

  Future<void> deleteProduct(String id);
}
