from django.db import transaction
from django.shortcuts import get_object_or_404
from rest_framework.exceptions import ValidationError

from catalog.models import Product
from .models import StockLevel, StockMovement


@transaction.atomic
def adjust_stock(*, store, product_id, movement_type, quantity, reason, user):
    """Apply one serialized stock change and append its immutable audit movement."""
    # Lock the product row first; this also serializes creation of the first
    # StockLevel row for that store/product on databases with row locking.
    product = get_object_or_404(
        Product.objects.select_for_update(), pk=product_id, store=store
    )
    stock, _ = StockLevel.objects.get_or_create(
        store=store, product=product, defaults={"quantity": 0}
    )
    stock = StockLevel.objects.select_for_update().get(pk=stock.pk)
    before = stock.quantity

    if movement_type == StockMovement.Type.STOCK_IN:
        delta = quantity
    elif movement_type == StockMovement.Type.STOCK_OUT:
        delta = -quantity
    elif movement_type == StockMovement.Type.ADJUSTMENT:
        delta = quantity
    else:
        raise ValidationError({"type": "Unsupported stock movement type."})

    after = before + delta
    if after < 0:
        raise ValidationError({"quantity": "Adjustment would make stock negative."})

    stock.quantity = after
    stock.save(update_fields=("quantity", "updated_at"))
    return StockMovement.objects.create(
        store=store,
        product=product,
        movement_type=movement_type,
        quantity_delta=delta,
        before_stock=before,
        after_stock=after,
        resulting_stock=after,
        reason=reason,
        performed_by=user,
    )
