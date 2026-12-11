import uuid
from django.db import models
from stores.models import Store

class Category(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name="categories")
    name = models.CharField(max_length=120)
    description = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    class Meta:
        ordering = ("name",)
        constraints = [models.UniqueConstraint(fields=("store", "name"), name="unique_category_name_per_store")]
    def __str__(self): return self.name

class Product(models.Model):
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name="products")
    category = models.ForeignKey(Category, on_delete=models.PROTECT, related_name="products")
    sku = models.CharField(max_length=64)
    name = models.CharField(max_length=180)
    selling_price = models.DecimalField(max_digits=12, decimal_places=2)
    image = models.ImageField(upload_to="products/%Y/%m/", blank=True, null=True)
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    class Meta:
        ordering = ("name",)
        constraints = [models.UniqueConstraint(fields=("store", "sku"), name="unique_product_sku_per_store"), models.CheckConstraint(condition=models.Q(selling_price__gte=0), name="product_price_nonnegative")]
    def __str__(self): return f"{self.sku} — {self.name}"
