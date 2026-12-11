from rest_framework import serializers

from .models import Store


class StoreSettingsSerializer(serializers.ModelSerializer):
    store_id = serializers.UUIDField(source="id", read_only=True)
    store_name = serializers.CharField(
        source="name", max_length=180, trim_whitespace=True
    )
    address = serializers.CharField(required=False, allow_blank=True, trim_whitespace=True)
    phone = serializers.CharField(
        required=False, allow_blank=True, max_length=40, trim_whitespace=True
    )
    email = serializers.EmailField(required=False, allow_blank=True)
    tax_rate_percent = serializers.DecimalField(
        max_digits=5, decimal_places=2, min_value=0, max_value=100
    )

    class Meta:
        model = Store
        fields = ("store_id", "store_name", "address", "phone", "email", "tax_rate_percent")

    def validate_store_name(self, value):
        if not value:
            raise serializers.ValidationError("Store name cannot be blank.")
        return value
