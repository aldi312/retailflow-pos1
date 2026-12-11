import uuid
from django.conf import settings
from django.db import models
from stores.models import Store
from catalog.models import Product

class StockLevel(models.Model):
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name="stock_levels")
    product = models.ForeignKey(Product, on_delete=models.CASCADE, related_name="stock_levels")
    quantity = models.PositiveIntegerField(default=0)
    updated_at = models.DateTimeField(auto_now=True)
    class Meta:
        constraints = [models.UniqueConstraint(fields=("store", "product"), name="unique_stock_per_store_product"), models.CheckConstraint(condition=models.Q(quantity__gte=0), name="stock_quantity_nonnegative")]

class StockMovement(models.Model):
    class Type(models.TextChoices):
        STOCK_IN = "stock_in", "Stock In"
        STOCK_OUT = "stock_out", "Stock Out"
        SALE = "sale", "Sale"
        RETURN = "return", "Return"
        ADJUSTMENT = "adjustment", "Adjustment"
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name="stock_movements")
    product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="stock_movements")
    movement_type = models.CharField(max_length=16, choices=Type.choices)
    quantity_delta = models.IntegerField()
    before_stock = models.PositiveIntegerField(default=0)
    after_stock = models.PositiveIntegerField(default=0)
    resulting_stock = models.PositiveIntegerField()
    reason = models.CharField(max_length=240, blank=True)
    reference = models.CharField(max_length=100, blank=True)
    performed_by = models.ForeignKey(settings.AUTH_USER_MODEL, null=True, blank=True, on_delete=models.SET_NULL)
    created_at = models.DateTimeField(auto_now_add=True)
    class Meta:
        ordering = ("-created_at",)
        constraints = [models.CheckConstraint(condition=~models.Q(quantity_delta=0), name="movement_delta_nonzero"), models.CheckConstraint(condition=models.Q(resulting_stock__gte=0), name="movement_result_nonnegative"), models.CheckConstraint(condition=models.Q(after_stock__gte=0), name="movement_after_nonnegative")]
