import os
import warnings

from PIL import Image, UnidentifiedImageError
from rest_framework import serializers
from django.db import transaction
from inventory.models import StockLevel
from .models import Category, Product

MAX_PRODUCT_IMAGE_SIZE = 5 * 1024 * 1024
SUPPORTED_IMAGE_EXTENSIONS = {
    "JPEG": {".jpg", ".jpeg"},
    "PNG": {".png"},
    "WEBP": {".webp"},
}

class CategorySerializer(serializers.ModelSerializer):
    product_count = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ("id", "name", "description", "product_count", "created_at")
        read_only_fields = ("id", "created_at")

    def get_product_count(self, obj):
        annotated_count = getattr(obj, "product_count", None)
        return annotated_count if annotated_count is not None else obj.products.count()
    def create(self, validated_data):
        return Category.objects.create(store=self.context["request"].store, **validated_data)

class ProductSerializer(serializers.ModelSerializer):
    category_id = serializers.UUIDField()
    category_name = serializers.CharField(source="category.name", read_only=True)
    stock_quantity = serializers.SerializerMethodField()
    image_url = serializers.SerializerMethodField()
    class Meta:
        model = Product
        fields = ("id", "sku", "name", "selling_price", "category_id", "category_name", "is_active", "stock_quantity", "image_url", "created_at", "updated_at")
        read_only_fields = ("id", "category_name", "stock_quantity", "image_url", "created_at", "updated_at")
    def get_stock_quantity(self, obj):
        return getattr(obj, "api_stock_quantity", 0)
    def get_image_url(self, obj):
        if not obj.image:
            return None
        url = obj.image.url
        request = self.context.get("request")
        return request.build_absolute_uri(url) if request else url
    def validate_category_id(self, value):
        if not Category.objects.filter(pk=value, store=self.context["request"].store).exists():
            raise serializers.ValidationError("Category does not belong to the selected store.")
        return value
    def create(self, validated_data):
        category_id = validated_data.pop("category_id")
        store = self.context["request"].store
        with transaction.atomic():
            product = Product.objects.create(
                store=store, category_id=category_id, **validated_data
            )
            StockLevel.objects.create(store=store, product=product, quantity=0)
        return product
    def update(self, instance, validated_data):
        instance.category_id = validated_data.pop("category_id", instance.category_id)
        return super().update(instance, validated_data)


class ProductImageUploadSerializer(serializers.Serializer):
    image = serializers.ImageField()

    def validate_image(self, image):
        if image.size > MAX_PRODUCT_IMAGE_SIZE:
            raise serializers.ValidationError("Image must not exceed 5 MB.")

        extension = os.path.splitext(image.name)[1].lower()
        try:
            with warnings.catch_warnings():
                warnings.simplefilter("error", Image.DecompressionBombWarning)
                with Image.open(image) as decoded:
                    image_format = decoded.format
                    decoded.verify()
        except (
            Image.DecompressionBombError,
            Image.DecompressionBombWarning,
            OSError,
            UnidentifiedImageError,
        ) as exc:
            raise serializers.ValidationError(
                "Upload a valid JPG, JPEG, PNG, or WebP image."
            ) from exc

        if extension not in SUPPORTED_IMAGE_EXTENSIONS.get(image_format, set()):
            raise serializers.ValidationError(
                "Image extension must match a supported JPG, JPEG, PNG, or WebP file."
            )
        image.seek(0)
        return image
