from rest_framework import generics, filters, status
from rest_framework.response import Response
from django_filters.rest_framework import DjangoFilterBackend
from .models import StockLevel, StockMovement
from .permissions import InventoryAdjustmentPermission, InventoryReadPermission
from .serializers import InventorySerializer, StockAdjustmentSerializer, StockMovementSerializer
from .services import adjust_stock

class InventoryListView(generics.ListAPIView):
    permission_classes = (InventoryReadPermission,)
    serializer_class = InventorySerializer
    filter_backends = (filters.SearchFilter, DjangoFilterBackend)
    search_fields = ("product__name", "product__sku")
    filterset_fields = ("product__category_id",)
    def get_queryset(self):
        qs = StockLevel.objects.filter(store=self.request.store).select_related("product", "product__category").order_by("product__name", "product_id")
        if self.request.query_params.get("low_stock_only", "").lower() in ("true", "1"):
            qs = qs.filter(quantity__lte=10)
        return qs

class MovementListView(generics.ListAPIView):
    permission_classes = (InventoryReadPermission,)
    serializer_class = StockMovementSerializer
    filter_backends = (filters.SearchFilter, DjangoFilterBackend)
    search_fields = ("product__name", "product__sku", "reference")
    filterset_fields = ("movement_type", "product_id")
    def get_queryset(self): return StockMovement.objects.filter(store=self.request.store).select_related("product", "performed_by")

class StockAdjustmentView(generics.GenericAPIView):
    permission_classes = (InventoryAdjustmentPermission,)
    serializer_class = StockAdjustmentSerializer

    def post(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        adjustment = dict(serializer.validated_data)
        adjustment["movement_type"] = adjustment.pop("type")
        movement = adjust_stock(
            store=request.store,
            user=request.user,
            **adjustment,
        )
        return Response(StockMovementSerializer(movement).data, status=status.HTTP_201_CREATED)
