from decimal import Decimal

from django.test import SimpleTestCase, TestCase
from rest_framework.test import APIClient

from accounts.models import User
from catalog.models import Category, Product
from inventory.models import StockLevel, StockMovement
from stores.models import Store, StoreMembership
from .models import CheckoutIdempotencyKey, SaleTransaction, SaleTransactionItem


class CheckoutCorsPreflightTests(SimpleTestCase):
    def test_flutter_checkout_preflight_allows_required_headers(self):
        response = self.client.options(
            "/api/v1/transactions/",
            HTTP_HOST="localhost",
            HTTP_ORIGIN="http://localhost:52661",
            HTTP_ACCESS_CONTROL_REQUEST_METHOD="POST",
            HTTP_ACCESS_CONTROL_REQUEST_HEADERS=(
                "authorization,content-type,idempotency-key,x-store-id"
            ),
        )

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response["Access-Control-Allow-Origin"], "http://localhost:52661"
        )
        allowed_headers = {
            header.strip().lower()
            for header in response["Access-Control-Allow-Headers"].split(",")
        }
        self.assertTrue(
            {"authorization", "content-type", "idempotency-key", "x-store-id"}
            .issubset(allowed_headers)
        )
        allowed_methods = {
            method.strip().upper()
            for method in response["Access-Control-Allow-Methods"].split(",")
        }
        self.assertIn("POST", allowed_methods)


class CheckoutTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.store = Store.objects.create(name="Sales Store", slug="sales-store", tax_rate_percent="10.00")
        self.other_store = Store.objects.create(name="Other Sales Store", slug="other-sales-store")
        self.owner = User.objects.create_user(email="sales-owner@example.test", password="a-secure-password", full_name="Store Owner")
        self.cashier = User.objects.create_user(email="sales-cashier@example.test", password="a-secure-password", full_name="Cashier One")
        self.inventory_staff = User.objects.create_user(email="sales-stock@example.test", password="a-secure-password", full_name="Stock Staff")
        for user, role in ((self.owner, "OWNER"), (self.cashier, "CASHIER"), (self.inventory_staff, "INVENTORY_STAFF")):
            StoreMembership.objects.create(user=user, store=self.store, role=role)
        StoreMembership.objects.create(user=self.owner, store=self.other_store, role="OWNER")
        self.category = Category.objects.create(store=self.store, name="Checkout")
        self.coffee = Product.objects.create(store=self.store, category=self.category, sku="COF-1", name="Coffee", selling_price="10.00")
        self.tea = Product.objects.create(store=self.store, category=self.category, sku="TEA-1", name="Tea", selling_price="5.25")
        self.coffee_stock = StockLevel.objects.create(store=self.store, product=self.coffee, quantity=10)
        self.tea_stock = StockLevel.objects.create(store=self.store, product=self.tea, quantity=4)
        self.other_category = Category.objects.create(store=self.other_store, name="Private")
        self.other_product = Product.objects.create(store=self.other_store, category=self.other_category, sku="PRIV-1", name="Private product", selling_price="1.00")
        StockLevel.objects.create(store=self.other_store, product=self.other_product, quantity=20)

    def use(self, user):
        self.client.force_authenticate(user=user)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)

    def payload(self, **overrides):
        data = {
            "idempotency_key": "checkout-test-key-001",
            "payment_method": "cash",
            "amount_tendered": "30.00",
            "discount_amount": "0.00",
            "items": [{"product_id": str(self.coffee.pk), "quantity": 2}],
        }
        data.update(overrides)
        return data

    def checkout(self, **overrides):
        return self.client.post("/api/v1/transactions/", self.payload(**overrides), format="json")

    def test_success_uses_server_prices_totals_and_persists_sale_and_movement(self):
        self.use(self.cashier)
        response = self.checkout(discount_amount="2.00", grand_total="0.01")
        self.assertEqual(response.status_code, 400)  # Client totals are not accepted.
        response = self.checkout(discount_amount="2.00")
        self.assertEqual(response.status_code, 201, response.data)
        self.coffee_stock.refresh_from_db()
        sale = SaleTransaction.objects.get()
        item = SaleTransactionItem.objects.get(transaction=sale)
        movement = StockMovement.objects.get()
        self.assertEqual(self.coffee_stock.quantity, 8)
        self.assertEqual(sale.subtotal, Decimal("20.00"))
        self.assertEqual(sale.discount_amount, Decimal("2.00"))
        self.assertEqual(sale.tax_amount, Decimal("1.80"))
        self.assertEqual(sale.grand_total, Decimal("19.80"))
        self.assertEqual(sale.change_due, Decimal("10.20"))
        self.assertEqual(item.unit_price, Decimal("10.00"))
        self.assertEqual(item.line_total, Decimal("20.00"))
        self.assertEqual(movement.quantity_delta, -2)
        self.assertEqual((movement.before_stock, movement.after_stock), (10, 8))
        self.assertEqual(movement.reference, sale.receipt_number)
        self.assertEqual(response.data["id"], str(sale.pk))
        self.assertEqual(response.data["items"][0]["product_name"], "Coffee")
        self.assertEqual(response.data["grand_total"], "19.80")
        movement_response = self.client.get("/api/v1/inventory/movements/")
        sale_movement = next(item for item in movement_response.data["results"] if item["movement_type"] == "sale")
        self.assertEqual(sale_movement["type"], "stock_out")

    def test_multiple_products_and_payment_methods(self):
        self.use(self.owner)
        response = self.checkout(
            payment_method="card",
            items=[
                {"product_id": str(self.coffee.pk), "quantity": 1},
                {"product_id": str(self.tea.pk), "quantity": 2},
            ],
        )
        self.assertEqual(response.status_code, 201, response.data)
        self.assertEqual(response.data["subtotal"], "20.50")
        self.assertEqual(response.data["tax_amount"], "2.05")
        self.assertEqual(response.data["grand_total"], "22.55")
        self.assertEqual(response.data["amount_tendered"], "22.55")
        self.assertEqual(len(response.data["items"]), 2)
        self.tea_stock.refresh_from_db()
        self.assertEqual(self.tea_stock.quantity, 2)

    def test_cash_underpayment_and_insufficient_stock_do_not_partially_write(self):
        self.use(self.cashier)
        underpaid = self.checkout(amount_tendered="19.00")
        self.assertEqual(underpaid.status_code, 400)
        insufficient = self.checkout(
            idempotency_key="different-key",
            amount_tendered="200.00",
            items=[
                {"product_id": str(self.coffee.pk), "quantity": 1},
                {"product_id": str(self.tea.pk), "quantity": 5},
            ],
        )
        self.assertEqual(insufficient.status_code, 400)
        self.assertEqual(SaleTransaction.objects.count(), 0)
        self.assertEqual(SaleTransactionItem.objects.count(), 0)
        self.assertEqual(StockMovement.objects.count(), 0)
        self.assertEqual(CheckoutIdempotencyKey.objects.count(), 0)
        self.coffee_stock.refresh_from_db()
        self.assertEqual(self.coffee_stock.quantity, 10)

    def test_inactive_and_foreign_store_products_are_rejected(self):
        self.use(self.cashier)
        self.coffee.is_active = False
        self.coffee.save(update_fields=("is_active",))
        inactive = self.checkout()
        self.assertEqual(inactive.status_code, 404)
        self.coffee.is_active = True
        self.coffee.save(update_fields=("is_active",))
        foreign = self.checkout(idempotency_key="foreign", items=[{"product_id": str(self.other_product.pk), "quantity": 1}])
        self.assertEqual(foreign.status_code, 404)
        self.assertFalse(SaleTransaction.objects.exists())
        self.assertFalse(StockMovement.objects.exists())

    def test_idempotent_replay_returns_same_transaction_and_does_not_rededuct(self):
        self.use(self.cashier)
        first = self.checkout()
        replay = self.checkout()
        self.assertEqual(first.status_code, 201, first.data)
        self.assertEqual(replay.status_code, 200, replay.data)
        self.assertEqual(replay.data["id"], first.data["id"])
        self.assertEqual(SaleTransaction.objects.count(), 1)
        self.assertEqual(StockMovement.objects.count(), 1)
        self.coffee_stock.refresh_from_db()
        self.assertEqual(self.coffee_stock.quantity, 8)

    def test_reused_key_with_changed_payload_is_conflict(self):
        self.use(self.cashier)
        self.assertEqual(self.checkout().status_code, 201)
        changed = self.checkout(amount_tendered="31.00")
        self.assertEqual(changed.status_code, 409)
        self.assertEqual(SaleTransaction.objects.count(), 1)
        self.coffee_stock.refresh_from_db()
        self.assertEqual(self.coffee_stock.quantity, 8)

    def test_header_and_body_idempotency_keys_must_agree(self):
        self.use(self.cashier)
        response = self.client.post(
            "/api/v1/transactions/",
            self.payload(),
            format="json",
            HTTP_IDEMPOTENCY_KEY="different-header-key",
        )
        self.assertEqual(response.status_code, 400)

    def test_roles_history_filters_detail_and_tenant_isolation(self):
        self.use(self.inventory_staff)
        denied = self.checkout()
        self.assertEqual(denied.status_code, 403)
        self.use(self.cashier)
        created = self.checkout()
        self.assertEqual(created.status_code, 201)
        listing = self.client.get("/api/v1/transactions/?payment_status=paid")
        self.assertEqual(listing.status_code, 200)
        self.assertEqual(listing.data["count"], 1)
        detail = self.client.get(f"/api/v1/transactions/{created.data['id']}/")
        self.assertEqual(detail.status_code, 200)
        self.assertEqual(detail.data["receipt_number"], created.data["receipt_number"])
        self.client.force_authenticate(user=self.owner)
        wrong_store = self.client.get(f"/api/v1/transactions/{created.data['id']}/", HTTP_X_STORE_ID=str(self.other_store.pk))
        self.assertEqual(wrong_store.status_code, 404)

    def test_stock_movement_and_sale_roll_back_if_a_later_write_fails(self):
        self.use(self.cashier)
        original_create = StockMovement.objects.create
        def fail_movement(**kwargs):
            raise RuntimeError("simulated audit write failure")
        StockMovement.objects.create = fail_movement
        try:
            with self.assertRaises(RuntimeError):
                self.checkout()
        finally:
            StockMovement.objects.create = original_create
        self.assertEqual(SaleTransaction.objects.count(), 0)
        self.assertEqual(SaleTransactionItem.objects.count(), 0)
        self.assertEqual(CheckoutIdempotencyKey.objects.count(), 0)
        self.coffee_stock.refresh_from_db()
        self.assertEqual(self.coffee_stock.quantity, 10)
