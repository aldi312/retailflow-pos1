from rest_framework import serializers

from .models import SaleTransaction


class CheckoutItemInputSerializer(serializers.Serializer):
    product_id = serializers.UUIDField()
    quantity = serializers.IntegerField(min_value=1)


class CheckoutInputSerializer(serializers.Serializer):
    idempotency_key = serializers.CharField(max_length=128, required=False, allow_blank=False, trim_whitespace=True)
    payment_method = serializers.ChoiceField(choices=SaleTransaction.PaymentMethod.choices)
    amount_tendered = serializers.DecimalField(max_digits=14, decimal_places=2, min_value=0)
    discount_amount = serializers.DecimalField(max_digits=14, decimal_places=2, min_value=0, default=0)
    items = CheckoutItemInputSerializer(many=True, allow_empty=False)

    def to_internal_value(self, data):
        allowed = {"idempotency_key", "payment_method", "amount_tendered", "discount_amount", "items"}
        unexpected = set(data.keys()) - allowed
        if unexpected:
            raise serializers.ValidationError({key: "This field is not accepted; prices and totals are server-calculated." for key in sorted(unexpected)})
        return super().to_internal_value(data)

    def validate(self, attrs):
        request = self.context["request"]
        body_key = attrs.get("idempotency_key")
        header_key = request.headers.get("Idempotency-Key")
        if body_key and header_key and body_key != header_key.strip():
            raise serializers.ValidationError({"idempotency_key": "Header and body keys must match."})
        key = header_key.strip() if header_key else body_key
        if not key:
            raise serializers.ValidationError({"idempotency_key": "Provide a key in the body or Idempotency-Key header."})
        attrs["idempotency_key"] = key
        product_ids = [item["product_id"] for item in attrs["items"]]
        if len(product_ids) != len(set(product_ids)):
            raise serializers.ValidationError({"items": "Each product may appear only once."})
        return attrs


class SaleTransactionItemSerializer(serializers.Serializer):
    product_id = serializers.UUIDField(read_only=True)
    product_name = serializers.CharField(read_only=True)
    sku = serializers.CharField(read_only=True)
    unit_price = serializers.DecimalField(max_digits=12, decimal_places=2, read_only=True)
    quantity = serializers.IntegerField(read_only=True)
    line_total = serializers.DecimalField(max_digits=14, decimal_places=2, read_only=True)


class SaleTransactionSerializer(serializers.ModelSerializer):
    items = SaleTransactionItemSerializer(many=True, read_only=True)

    class Meta:
        model = SaleTransaction
        fields = (
            "id", "receipt_number", "cashier_name", "items", "subtotal",
            "discount_amount", "tax_amount", "grand_total", "payment_method",
            "payment_status", "amount_tendered", "change_due", "created_at",
        )
        read_only_fields = fields
