import 'package:equatable/equatable.dart';

enum StockAdjustmentType {
  stockIn('stock_in', 'Stock In (+)'),
  stockOut('stock_out', 'Stock Out (-)');

  const StockAdjustmentType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static StockAdjustmentType fromApi(String? value) {
    return value == 'stock_out'
        ? StockAdjustmentType.stockOut
        : StockAdjustmentType.stockIn;
  }
}

class InventoryItem extends Equatable {
  const InventoryItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.categoryName,
    required this.currentStock,
    required this.lowStockThreshold,
  });

  final String productId;
  final String productName;
  final String sku;
  final String categoryName;
  final int currentStock;
  final int lowStockThreshold;

  bool get isOutOfStock => currentStock <= 0;
  bool get isLowStock => currentStock <= lowStockThreshold;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      productId: (json['product_id'] ?? json['id'] ?? '').toString(),
      productName: (json['product_name'] ?? json['name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      categoryName: (json['category_name'] ?? 'General').toString(),
      currentStock: int.tryParse(
            (json['current_stock'] ?? json['stock_quantity'] ?? 0).toString(),
          ) ??
          0,
      lowStockThreshold:
          int.tryParse((json['low_stock_threshold'] ?? 10).toString()) ?? 10,
    );
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        sku,
        categoryName,
        currentStock,
        lowStockThreshold,
      ];
}

class StockMovement extends Equatable {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.sku,
    required this.type,
    required this.quantityDelta,
    required this.resultingStock,
    required this.reason,
    required this.performedBy,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String productName;
  final String sku;
  final StockAdjustmentType type;
  final int quantityDelta;
  final int resultingStock;
  final String reason;
  final String performedBy;
  final DateTime createdAt;

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    return StockMovement(
      id: (json['id'] ?? '').toString(),
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      type: StockAdjustmentType.fromApi(json['type'] as String?),
      quantityDelta:
          int.tryParse((json['quantity_delta'] ?? 0).toString()) ?? 0,
      resultingStock:
          int.tryParse((json['resulting_stock'] ?? 0).toString()) ?? 0,
      reason: (json['reason'] ?? '').toString(),
      performedBy: (json['performed_by'] ?? 'System').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        productName,
        sku,
        type,
        quantityDelta,
        resultingStock,
        reason,
        performedBy,
        createdAt,
      ];
}

class StockAdjustmentInput {
  const StockAdjustmentInput({
    required this.productId,
    required this.type,
    required this.quantity,
    required this.reason,
  });

  final String productId;
  final StockAdjustmentType type;
  final int quantity;
  final String reason;

  Map<String, dynamic> toPayload() => {
        'product_id': productId,
        'type': type.apiValue,
        'quantity': quantity,
        'reason': reason.trim(),
      };
}
