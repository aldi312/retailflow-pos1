import uuid

from django.conf import settings
from django.db import models
from django.utils import timezone

from catalog.models import Product
from stores.models import Store


class SaleTransaction(models.Model):
    class PaymentMethod(models.TextChoices):
        CASH = "cash", "Cash"
        CARD = "card", "Card"
        TRANSFER = "transfer", "Bank Transfer"
        EWALLET = "ewallet", "E-Wallet"

    class PaymentStatus(models.TextChoices):
        PAID = "paid", "Paid"
        PENDING = "pending", "Pending"
        REFUNDED = "refunded", "Refunded"
        VOIDED = "voided", "Voided"

    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    receipt_number = models.CharField(max_length=40, unique=True)
    store = models.ForeignKey(Store, on_delete=models.PROTECT, related_name="transactions")
    cashier = models.ForeignKey(settings.AUTH_USER_MODEL, null=True, on_delete=models.SET_NULL, related_name="sales_transactions")
    cashier_name = models.CharField(max_length=180)
    created_at = models.DateTimeField(default=timezone.now, db_index=True)
    subtotal = models.DecimalField(max_digits=14, decimal_places=2)
    discount_amount = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    tax_amount = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    grand_total = models.DecimalField(max_digits=14, decimal_places=2)
    payment_method = models.CharField(max_length=12, choices=PaymentMethod.choices)
    payment_status = models.CharField(max_length=12, choices=PaymentStatus.choices, default=PaymentStatus.PAID)
    amount_tendered = models.DecimalField(max_digits=14, decimal_places=2)
    change_due = models.DecimalField(max_digits=14, decimal_places=2, default=0)

    class Meta:
        ordering = ("-created_at", "-receipt_number")
        indexes = [models.Index(fields=("store", "created_at"), name="sale_store_created_idx")]


class SaleTransactionItem(models.Model):
    transaction = models.ForeignKey(SaleTransaction, on_delete=models.CASCADE, related_name="items")
    product = models.ForeignKey(Product, on_delete=models.PROTECT, related_name="sale_items")
    product_name = models.CharField(max_length=180)
    sku = models.CharField(max_length=64)
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    quantity = models.PositiveIntegerField()
    line_total = models.DecimalField(max_digits=14, decimal_places=2)

    class Meta:
        ordering = ("id",)
        constraints = [models.CheckConstraint(condition=models.Q(quantity__gt=0), name="sale_item_quantity_positive")]


class CheckoutIdempotencyKey(models.Model):
    store = models.ForeignKey(Store, on_delete=models.CASCADE, related_name="checkout_idempotency_keys")
    cashier = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="checkout_idempotency_keys")
    key = models.CharField(max_length=128)
    fingerprint = models.CharField(max_length=64)
    transaction = models.OneToOneField(SaleTransaction, null=True, blank=True, on_delete=models.CASCADE, related_name="idempotency_record")
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        constraints = [models.UniqueConstraint(fields=("store", "cashier", "key"), name="unique_checkout_key_store_cashier")]
