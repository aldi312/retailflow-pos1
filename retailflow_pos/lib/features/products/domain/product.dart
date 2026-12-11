import 'package:equatable/equatable.dart';

enum ProductStatus {
  active('active', 'Active'),
  inactive('inactive', 'Inactive');

  const ProductStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ProductStatus fromApi(String? value) {
    return value == 'inactive' ? ProductStatus.inactive : ProductStatus.active;
  }
}

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.sku,
    this.barcode = '',
    required this.categoryId,
    required this.categoryName,
    required this.sellingPrice,
    required this.costPrice,
    required this.stockQuantity,
    this.lowStockThreshold = 10,
    this.status = ProductStatus.active,
    this.imageUrl,
    this.description = '',
  });

  final String id;
  final String name;
  final String sku;
  final String barcode;
  final String categoryId;
  final String categoryName;
  final double sellingPrice;
  final double costPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final ProductStatus status;
  final String? imageUrl;
  final String description;

  bool get isLowStock => stockQuantity <= lowStockThreshold;
  bool get isOutOfStock => stockQuantity <= 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      barcode: (json['barcode'] ?? '').toString(),
      categoryId: (json['category_id'] ?? json['category'] ?? '').toString(),
      categoryName: (json['category_name'] ?? 'Uncategorized').toString(),
      sellingPrice:
          double.tryParse((json['selling_price'] ?? 0).toString()) ?? 0.0,
      costPrice: double.tryParse((json['cost_price'] ?? 0).toString()) ?? 0.0,
      stockQuantity:
          int.tryParse((json['stock_quantity'] ?? 0).toString()) ?? 0,
      lowStockThreshold:
          int.tryParse((json['low_stock_threshold'] ?? 10).toString()) ?? 10,
      status: ProductStatus.fromApi(
        json['status'] as String? ??
            ((json['is_active'] as bool? ?? true) ? 'active' : 'inactive'),
      ),
      imageUrl: json['image_url'] as String?,
      description: (json['description'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sku': sku,
        'barcode': barcode,
        'category_id': categoryId,
        'category_name': categoryName,
        'selling_price': sellingPrice,
        'cost_price': costPrice,
        'stock_quantity': stockQuantity,
        'low_stock_threshold': lowStockThreshold,
        'status': status.apiValue,
        'image_url': imageUrl,
        'description': description,
      };

  Product copyWith({
    String? id,
    String? name,
    String? sku,
    String? barcode,
    String? categoryId,
    String? categoryName,
    double? sellingPrice,
    double? costPrice,
    int? stockQuantity,
    int? lowStockThreshold,
    ProductStatus? status,
    String? imageUrl,
    String? description,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPrice: costPrice ?? this.costPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      status: status ?? this.status,
      imageUrl: imageUrl ?? this.imageUrl,
      description: description ?? this.description,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        sku,
        barcode,
        categoryId,
        categoryName,
        sellingPrice,
        costPrice,
        stockQuantity,
        lowStockThreshold,
        status,
        imageUrl,
        description,
      ];
}

class ProductInput {
  const ProductInput({
    required this.name,
    required this.sku,
    required this.barcode,
    required this.categoryId,
    required this.categoryName,
    required this.sellingPrice,
    required this.costPrice,
    required this.stockQuantity,
    required this.lowStockThreshold,
    required this.status,
    this.description = '',
  });

  final String name;
  final String sku;
  final String barcode;
  final String categoryId;
  final String categoryName;
  final double sellingPrice;
  final double costPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final ProductStatus status;
  final String description;

  Map<String, dynamic> toPayload() => {
        'name': name.trim(),
        'sku': sku.trim(),
        'barcode': barcode.trim(),
        'category_id': categoryId,
        'selling_price': sellingPrice,
        'cost_price': costPrice,
        'stock_quantity': stockQuantity,
        'low_stock_threshold': lowStockThreshold,
        'status': status.apiValue,
        'description': description.trim(),
      };
}
