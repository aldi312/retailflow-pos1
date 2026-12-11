import hashlib
import json
import uuid
from decimal import Decimal, ROUND_HALF_UP

from django.db import IntegrityError, transaction
from django.utils import timezone
from rest_framework.exceptions import APIException, NotFound, ValidationError

from catalog.models import Product
from inventory.models import StockLevel, StockMovement
from .models import CheckoutIdempotencyKey, SaleTransaction, SaleTransactionItem

CENT = Decimal("0.01")


class IdempotencyConflict(APIException):
    status_code = 409
    default_detail = "Idempotency key was already used for a different checkout request."
    default_code = "idempotency_conflict"


def _fingerprint(payload):
    canonical = {
        "payment_method": payload["payment_method"],
        "amount_tendered": str(payload["amount_tendered"].quantize(CENT)),
        "discount_amount": str(payload["discount_amount"].quantize(CENT)),
        "items": sorted(
            ({"product_id": str(item["product_id"]), "quantity": item["quantity"]} for item in payload["items"]),
            key=lambda item: item["product_id"],
        ),
    }
    serialized = json.dumps(canonical, sort_keys=True, separators=(",", ":"))
    return hashlib.sha256(serialized.encode("utf-8")).hexdigest()


def _get_or_create_idempotency_record(*, store, cashier, key, fingerprint):
    record = CheckoutIdempotencyKey.objects.select_for_update().filter(
        store=store, cashier=cashier, key=key
    ).first()
    if record:
        if record.fingerprint != fingerprint:
            raise IdempotencyConflict()
        return record, True
    try:
        # Savepoint lets a concurrent unique-key winner commit without marking
        # the encompassing checkout transaction as broken.
        with transaction.atomic():
            record = CheckoutIdempotencyKey.objects.create(
                store=store, cashier=cashier, key=key, fingerprint=fingerprint
            )
        return record, False
    except IntegrityError:
        record = CheckoutIdempotencyKey.objects.select_for_update().get(
            store=store, cashier=cashier, key=key
        )
        if record.fingerprint != fingerprint:
            raise IdempotencyConflict()
        return record, True


@transaction.atomic
def create_sale(*, store, cashier, payload):
    fingerprint = _fingerprint(payload)
    idempotency_record, replay = _get_or_create_idempotency_record(
        store=store,
        cashier=cashier,
        key=payload["idempotency_key"],
        fingerprint=fingerprint,
    )
    if replay:
        if idempotency_record.transaction_id is None:
            raise APIException("Checkout idempotency record is incomplete.")
        return idempotency_record.transaction, True

    item_inputs = sorted(payload["items"], key=lambda item: str(item["product_id"]))
    product_ids = [item["product_id"] for item in item_inputs]
    products = list(
        Product.objects.select_for_update()
        .filter(store=store, pk__in=product_ids, is_active=True)
        .order_by("pk")
        .select_related("category")
    )
    product_by_id = {product.pk: product for product in products}
    if len(product_by_id) != len(product_ids):
        # Avoid revealing whether a missing product belongs to another tenant.
        raise NotFound("One or more products are unavailable in this store.")

    levels = list(
        StockLevel.objects.select_for_update()
        .filter(store=store, product_id__in=product_ids)
        .order_by("product_id")
    )
    level_by_product = {level.product_id: level for level in levels}
    for product in products:
        if product.pk not in level_by_product:
            level_by_product[product.pk] = StockLevel.objects.create(
                store=store, product=product, quantity=0
            )

    line_data = []
    subtotal = Decimal("0.00")
    for item in item_inputs:
        product = product_by_id[item["product_id"]]
        quantity = item["quantity"]
        level = level_by_product[product.pk]
        if level.quantity < quantity:
            raise ValidationError({"items": f"Insufficient stock for {product.sku}."})
        line_total = (product.selling_price * quantity).quantize(CENT, rounding=ROUND_HALF_UP)
        subtotal += line_total
        line_data.append((product, quantity, line_total, level))

    discount = payload["discount_amount"].quantize(CENT, rounding=ROUND_HALF_UP)
    if discount > subtotal:
        raise ValidationError({"discount_amount": "Discount cannot exceed the subtotal."})
    taxable = subtotal - discount
    tax_amount = (taxable * store.tax_rate_percent / Decimal("100")).quantize(CENT, rounding=ROUND_HALF_UP)
    grand_total = taxable + tax_amount
    payment_method = payload["payment_method"]
    tendered_input = payload["amount_tendered"].quantize(CENT, rounding=ROUND_HALF_UP)
    if payment_method == SaleTransaction.PaymentMethod.CASH:
        if tendered_input < grand_total:
            raise ValidationError({"amount_tendered": "Cash tendered is less than the server-calculated total."})
        amount_tendered = tendered_input
        change_due = tendered_input - grand_total
    else:
        # Flutter supplies its estimated due for non-cash methods. Persist the
        # server-calculated amount, never that client estimate.
        amount_tendered = grand_total
        change_due = Decimal("0.00")

    now = timezone.now()
    receipt = f"RF-{now:%Y%m%d}-{uuid.uuid4().hex[:12].upper()}"
    sale = SaleTransaction.objects.create(
        receipt_number=receipt,
        store=store,
        cashier=cashier,
        cashier_name=cashier.full_name,
        created_at=now,
        subtotal=subtotal,
        discount_amount=discount,
        tax_amount=tax_amount,
        grand_total=grand_total,
        payment_method=payment_method,
        payment_status=SaleTransaction.PaymentStatus.PAID,
        amount_tendered=amount_tendered,
        change_due=change_due,
    )
    for product, quantity, line_total, level in line_data:
        before = level.quantity
        after = before - quantity
        level.quantity = after
        level.save(update_fields=("quantity", "updated_at"))
        SaleTransactionItem.objects.create(
            transaction=sale,
            product=product,
            product_name=product.name,
            sku=product.sku,
            unit_price=product.selling_price,
            quantity=quantity,
            line_total=line_total,
        )
        StockMovement.objects.create(
            store=store,
            product=product,
            movement_type=StockMovement.Type.SALE,
            quantity_delta=-quantity,
            before_stock=before,
            after_stock=after,
            resulting_stock=after,
            reason=f"Sale {receipt}",
            reference=receipt,
            performed_by=cashier,
        )
    idempotency_record.transaction = sale
    idempotency_record.save(update_fields=("transaction",))
    return sale, False
