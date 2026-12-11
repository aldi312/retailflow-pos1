from datetime import timedelta
from decimal import Decimal

from django.test import TestCase
from django.utils import timezone
from rest_framework.test import APIClient

from accounts.models import User
from catalog.models import Category, Product
from stores.models import Store, StoreMembership

from .models import SaleTransaction, SaleTransactionItem


class SalesReportApiTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.store = Store.objects.create(name="Report Store", slug="report-store")
        self.other_store = Store.objects.create(name="Other Report Store", slug="other-report-store")
        self.owner = User.objects.create_user(
            email="reports-owner@example.test",
            password="secure-password",
            full_name="Reports Owner",
        )
        StoreMembership.objects.create(user=self.owner, store=self.store, role="OWNER")
        StoreMembership.objects.create(user=self.owner, store=self.other_store, role="OWNER")
        self.client.force_authenticate(user=self.owner)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)
        self.product = Product.objects.create(
            store=self.store,
            category=Category.objects.create(store=self.store, name="Reports"),
            sku="REPORT-1",
            name="Report Product",
            selling_price="25.00",
        )

    def create_sale(self, *, store, status, total, days_ago=0, quantity=2):
        sale = SaleTransaction.objects.create(
            receipt_number=f"R-{store.pk}-{status}-{days_ago}-{total}",
            store=store,
            cashier=self.owner,
            cashier_name="Owner",
            created_at=timezone.now() - timedelta(days=days_ago),
            subtotal=total,
            discount_amount=Decimal("0.00"),
            tax_amount=Decimal("0.00"),
            grand_total=total,
            payment_method="cash",
            payment_status=status,
            amount_tendered=total,
        )
        if store == self.store:
            SaleTransactionItem.objects.create(
                transaction=sale,
                product=self.product,
                product_name=self.product.name,
                sku=self.product.sku,
                unit_price=Decimal("25.00"),
                quantity=quantity,
                line_total=total,
            )
        return sale

    def test_report_uses_only_paid_rows_from_active_store(self):
        self.create_sale(store=self.store, status="paid", total=Decimal("50.00"))
        self.create_sale(store=self.store, status="pending", total=Decimal("90.00"))
        self.create_sale(store=self.other_store, status="paid", total=Decimal("200.00"))

        response = self.client.get("/api/v1/reports/sales/?period=today")

        self.assertEqual(response.status_code, 200, response.data)
        self.assertEqual(Decimal(str(response.data["total_revenue"])), Decimal("50.00"))
        self.assertEqual(response.data["total_transactions"], 1)
        self.assertEqual(
            Decimal(str(response.data["average_order_value"])), Decimal("50.00")
        )
        self.assertEqual(response.data["units_sold"], 2)
        self.assertEqual(response.data["best_selling_products"][0]["sku"], "REPORT-1")

    def test_custom_date_range_validates_and_filters(self):
        self.create_sale(store=self.store, status="paid", total=Decimal("40.00"), days_ago=10)
        today = timezone.localdate()
        response = self.client.get(
            "/api/v1/reports/sales/",
            {"period": "custom", "start_date": today.isoformat(), "end_date": today.isoformat()},
        )
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["total_transactions"], 0)
        invalid = self.client.get(
            "/api/v1/reports/sales/",
            {"period": "custom", "start_date": "2026-12-10", "end_date": "2026-12-01"},
        )
        self.assertEqual(invalid.status_code, 400)

    def test_report_rejects_foreign_store_membership_selection(self):
        stranger = User.objects.create_user(
            email="reports-stranger@example.test",
            password="secure-password",
            full_name="Reports Stranger",
        )
        self.client.force_authenticate(user=stranger)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)
        self.assertEqual(self.client.get("/api/v1/reports/sales/").status_code, 403)
