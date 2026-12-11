from rest_framework import serializers
from .models import StockLevel, StockMovement

class InventorySerializer(serializers.ModelSerializer):
    product_id = serializers.UUIDField(source="product.id", read_only=True)
    product_name = serializers.CharField(source="product.name", read_only=True)
    sku = serializers.CharField(source="product.sku", read_only=True)
    category_name = serializers.CharField(source="product.category.name", read_only=True)
    current_stock = serializers.IntegerField(source="quantity", read_only=True)
    low_stock_threshold = serializers.IntegerField(default=10, read_only=True)
    class Meta:
        model = StockLevel
        fields = ("product_id", "product_name", "sku", "category_name", "current_stock", "low_stock_threshold", "updated_at")

class StockMovementSerializer(serializers.ModelSerializer):
    store = serializers.UUIDField(source="store.id", read_only=True)
    product_id = serializers.UUIDField(source="product.id", read_only=True)
    product_name = serializers.CharField(source="product.name", read_only=True)
    sku = serializers.CharField(source="product.sku", read_only=True)
    type = serializers.SerializerMethodField()
    movement_type = serializers.CharField(read_only=True)
    performed_by_name = serializers.CharField(source="performed_by.full_name", read_only=True, default="System")
    performed_by = serializers.CharField(source="performed_by.full_name", read_only=True, default="System")
    class Meta:
        model = StockMovement
        fields = ("id", "store", "product_id", "product_name", "sku", "type", "movement_type", "quantity_delta", "before_stock", "after_stock", "resulting_stock", "reason", "performed_by", "performed_by_name", "created_at")

    def get_type(self, obj):
        if obj.movement_type in (StockMovement.Type.ADJUSTMENT, StockMovement.Type.SALE):
            return StockMovement.Type.STOCK_IN if obj.quantity_delta > 0 else StockMovement.Type.STOCK_OUT
        return obj.movement_type

class StockAdjustmentSerializer(serializers.Serializer):
    product_id = serializers.UUIDField()
    type = serializers.ChoiceField(choices=("stock_in", "stock_out", "adjustment"))
    quantity = serializers.IntegerField()
    reason = serializers.CharField(max_length=240, allow_blank=False, trim_whitespace=True)

    def validate_quantity(self, value):
        if value == 0:
            raise serializers.ValidationError("Quantity must not be zero.")
        return value

    def validate_reason(self, value):
        if not value.strip():
            raise serializers.ValidationError("A reason is required.")
        return value.strip()

    def validate(self, attrs):
        if attrs["type"] in ("stock_in", "stock_out") and attrs["quantity"] < 0:
            raise serializers.ValidationError({"quantity": "Use a positive quantity for stock_in/stock_out."})
        return attrs
