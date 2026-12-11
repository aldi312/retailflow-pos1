from django.db import transaction
from django.db.models import Count, OuterRef, Subquery, Value, IntegerField
from django.db.models.functions import Coalesce
from rest_framework import status
from rest_framework.decorators import action
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.viewsets import ModelViewSet
from .models import Category, Product
from .permissions import CatalogRolePermission
from .serializers import CategorySerializer, ProductImageUploadSerializer, ProductSerializer
from inventory.models import StockLevel

class StoreScopedViewSet(ModelViewSet):
    permission_classes = (CatalogRolePermission,)
    def perform_destroy(self, instance):
        if instance.store_id != self.request.store.id:
            from rest_framework.exceptions import NotFound
            raise NotFound()
        instance.delete()

class CategoryViewSet(StoreScopedViewSet):
    serializer_class = CategorySerializer
    search_fields = ("name",)
    def get_queryset(self):
        return (
            Category.objects.filter(store=self.request.store)
            .annotate(product_count=Count("products"))
            .order_by("name", "id")
        )

class ProductViewSet(StoreScopedViewSet):
    serializer_class = ProductSerializer
    filterset_fields = ("category_id", "is_active")
    search_fields = ("name", "sku")
    ordering_fields = ("name", "selling_price", "created_at")
    def get_queryset(self):
        stock = StockLevel.objects.filter(store=self.request.store, product=OuterRef("pk")).values("quantity")[:1]
        return Product.objects.filter(store=self.request.store).select_related("category").annotate(api_stock_quantity=Coalesce(Subquery(stock, output_field=IntegerField()), Value(0)))

    @action(
        detail=True,
        methods=("post", "delete"),
        url_path="image",
        parser_classes=(MultiPartParser, FormParser),
    )
    def image(self, request, pk=None):
        product = self.get_object()

        if request.method == "DELETE":
            old_image = product.image
            if old_image:
                product.image = None
                with transaction.atomic():
                    product.save(update_fields=("image", "updated_at"))
                    transaction.on_commit(lambda: old_image.delete(save=False))
            return Response(ProductSerializer(product, context=self.get_serializer_context()).data)

        serializer = ProductImageUploadSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        old_image = product.image
        product.image = serializer.validated_data["image"]
        with transaction.atomic():
            product.save(update_fields=("image", "updated_at"))
            if old_image and old_image.name != product.image.name:
                transaction.on_commit(lambda: old_image.delete(save=False))
        return Response(
            ProductSerializer(product, context=self.get_serializer_context()).data,
            status=status.HTTP_200_OK,
        )
