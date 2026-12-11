from decimal import Decimal

from django.test import TestCase
from rest_framework.test import APIClient

from accounts.models import User

from .models import Store, StoreMembership


class StoreSettingsApiTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.store = Store.objects.create(name="Store A", slug="store-a")
        self.other_store = Store.objects.create(name="Store B", slug="store-b")
        self.owner = User.objects.create_user(
            email="settings-owner@example.test",
            password="secure-password",
            full_name="Settings Owner",
        )
        self.cashier = User.objects.create_user(
            email="settings-cashier@example.test",
            password="secure-password",
            full_name="Settings Cashier",
        )
        StoreMembership.objects.create(user=self.owner, store=self.store, role="OWNER")
        StoreMembership.objects.create(user=self.owner, store=self.other_store, role="OWNER")
        StoreMembership.objects.create(user=self.cashier, store=self.store, role="CASHIER")

    def use(self, user, store=None):
        self.client.force_authenticate(user=user)
        self.client.defaults["HTTP_X_STORE_ID"] = str((store or self.store).pk)

    def test_owner_reads_updates_and_reads_back_contact_and_tax_settings(self):
        self.use(self.owner)
        response = self.client.patch(
            "/api/v1/settings/",
            {
                "store_name": "Updated Store",
                "address": "Jl. Merdeka 1",
                "phone": "0215551234",
                "email": "store@example.test",
                "tax_rate_percent": "11.00",
            },
            format="json",
        )
        self.assertEqual(response.status_code, 200, response.data)
        self.store.refresh_from_db()
        self.assertEqual(self.store.name, "Updated Store")
        self.assertEqual(self.store.address, "Jl. Merdeka 1")
        self.assertEqual(self.store.tax_rate_percent, Decimal("11.00"))
        reread = self.client.get("/api/v1/settings/")
        self.assertEqual(reread.status_code, 200)
        self.assertEqual(reread.data["email"], "store@example.test")

    def test_membership_isolation_and_owner_only_writes(self):
        self.use(self.owner, self.other_store)
        other = self.client.get("/api/v1/settings/")
        self.assertEqual(other.data["store_name"], "Store B")
        self.use(self.cashier)
        self.assertEqual(self.client.get("/api/v1/settings/").status_code, 200)
        denied = self.client.patch(
            "/api/v1/settings/", {"store_name": "Forbidden"}, format="json"
        )
        self.assertEqual(denied.status_code, 403)
        self.use(self.owner, Store.objects.create(name="Unrelated", slug="unrelated"))
        self.assertEqual(self.client.get("/api/v1/settings/").status_code, 403)

    def test_invalid_settings_are_rejected_without_writing(self):
        self.use(self.owner)
        response = self.client.patch(
            "/api/v1/settings/",
            {"store_name": " ", "email": "not-an-email", "tax_rate_percent": "101"},
            format="json",
        )
        self.assertEqual(response.status_code, 400)
        self.store.refresh_from_db()
        self.assertEqual(self.store.name, "Store A")
