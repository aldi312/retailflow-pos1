from rest_framework.test import APIClient
from django.test import TestCase

from accounts.models import User
from catalog.models import Category, Product
from stores.models import Store, StoreMembership
from .models import StockLevel, StockMovement


class InventoryOperationsTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.store = Store.objects.create(name="Operations Store", slug="operations-store")
        self.other_store = Store.objects.create(name="Other Store", slug="other-store")
        self.owner = User.objects.create_user(email="inv-owner@example.test", password="a-secure-password", full_name="Owner")
        self.staff = User.objects.create_user(email="inv-staff@example.test", password="a-secure-password", full_name="Inventory Staff")
        self.cashier = User.objects.create_user(email="inv-cashier@example.test", password="a-secure-password", full_name="Cashier")
        for user, role in ((self.owner, "OWNER"), (self.staff, "INVENTORY_STAFF"), (self.cashier, "CASHIER")):
            StoreMembership.objects.create(user=user, store=self.store, role=role)
        self.category = Category.objects.create(store=self.store, name="Stock")
        self.product = Product.objects.create(store=self.store, category=self.category, sku="STK-1", name="Test stock", selling_price="3.25")
        self.stock = StockLevel.objects.create(store=self.store, product=self.product, quantity=5)
        self.other_category = Category.objects.create(store=self.other_store, name="Other")
        self.other_product = Product.objects.create(store=self.other_store, category=self.other_category, sku="OTHER-1", name="Private", selling_price="1.00")
        StockLevel.objects.create(store=self.other_store, product=self.other_product, quantity=50)

    def use(self, user):
        self.client.force_authenticate(user=user)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)

    def post_adjustment(self, **overrides):
        payload = {"product_id": str(self.product.pk), "type": "stock_in", "quantity": 4, "reason": "Supplier delivery"}
        payload.update(overrides)
        return self.client.post("/api/v1/inventory/adjustments/", payload, format="json")

    def test_stock_in_creates_audited_movement(self):
        self.use(self.owner)
        response = self.post_adjustment()
        self.assertEqual(response.status_code, 201, response.data)
        self.stock.refresh_from_db()
        self.assertEqual(self.stock.quantity, 9)
        self.assertEqual(response.data["before_stock"], 5)
        self.assertEqual(response.data["after_stock"], 9)
        self.assertEqual(response.data["quantity_delta"], 4)
        self.assertEqual(response.data["reason"], "Supplier delivery")
        self.assertEqual(response.data["performed_by"], self.owner.full_name)
        self.assertEqual(response.data["store"], str(self.store.pk))

    def test_stock_out_and_correction_record_signed_delta(self):
        self.use(self.staff)
        out = self.post_adjustment(type="stock_out", quantity=2, reason="Damaged goods")
        self.assertEqual(out.status_code, 201, out.data)
        self.assertEqual(out.data["quantity_delta"], -2)
        self.assertEqual(out.data["before_stock"], 5)
        self.assertEqual(out.data["after_stock"], 3)
        correction = self.post_adjustment(type="adjustment", quantity=-1, reason="Cycle count correction")
        self.assertEqual(correction.status_code, 201, correction.data)
        self.assertEqual(correction.data["movement_type"], "adjustment")
        self.assertEqual(correction.data["type"], "stock_out")
        self.stock.refresh_from_db()
        self.assertEqual(self.stock.quantity, 2)

    def test_negative_stock_and_invalid_reasons_are_rejected_without_audit_write(self):
        self.use(self.owner)
        too_much = self.post_adjustment(type="stock_out", quantity=6, reason="Write-off")
        self.assertEqual(too_much.status_code, 400)
        empty_reason = self.post_adjustment(reason="   ")
        self.assertEqual(empty_reason.status_code, 400)
        zero = self.post_adjustment(quantity=0)
        self.assertEqual(zero.status_code, 400)
        self.stock.refresh_from_db()
        self.assertEqual(self.stock.quantity, 5)
        self.assertEqual(StockMovement.objects.count(), 0)

    def test_cashier_cannot_adjust_stock(self):
        self.use(self.cashier)
        response = self.post_adjustment()
        self.assertEqual(response.status_code, 403)
        self.stock.refresh_from_db()
        self.assertEqual(self.stock.quantity, 5)
        self.assertFalse(StockMovement.objects.exists())

    def test_foreign_store_product_is_not_visible_or_adjustable(self):
        self.use(self.owner)
        response = self.post_adjustment(product_id=str(self.other_product.pk))
        self.assertEqual(response.status_code, 404)
        self.assertEqual(self.client.get("/api/v1/inventory/").data["count"], 1)
        other_level = StockLevel.objects.get(product=self.other_product)
        self.assertEqual(other_level.quantity, 50)
        self.assertFalse(StockMovement.objects.exists())

    def test_adjustment_requires_authenticated_store_membership(self):
        response = self.client.post("/api/v1/inventory/adjustments/", {}, format="json")
        self.assertEqual(response.status_code, 401)
