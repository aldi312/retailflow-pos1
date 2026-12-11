from django.db import IntegrityError, transaction
from django.core.management import call_command, CommandError
from django.test import TestCase
from rest_framework.test import APIClient
from unittest.mock import patch
from stores.models import Store, StoreMembership
from catalog.models import Category, Product
from inventory.models import StockLevel, StockMovement
from .models import User

class BackendFoundationTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.store = Store.objects.create(name="Store One", slug="store-one")
        self.other_store = Store.objects.create(name="Store Two", slug="store-two")
        self.owner = User.objects.create_user(email="owner@example.test", password="a-secure-password", full_name="Store Owner")
        self.member = User.objects.create_user(email="staff@example.test", password="a-secure-password", full_name="Staff Member")
        self.cashier = User.objects.create_user(email="cashier@example.test", password="a-secure-password", full_name="Cashier")
        StoreMembership.objects.create(user=self.owner, store=self.store, role=StoreMembership.Role.OWNER)
        StoreMembership.objects.create(user=self.member, store=self.store, role=StoreMembership.Role.INVENTORY_STAFF)
        StoreMembership.objects.create(user=self.cashier, store=self.store, role=StoreMembership.Role.CASHIER)
        StoreMembership.objects.create(user=self.owner, store=self.other_store, role=StoreMembership.Role.OWNER)
        self.category = Category.objects.create(store=self.store, name="Beverages")
        self.product = Product.objects.create(store=self.store, category=self.category, sku="BEV-1", name="Coffee", selling_price="2.50")
        StockLevel.objects.create(store=self.store, product=self.product, quantity=8)
        StockMovement.objects.create(store=self.store, product=self.product, movement_type="stock_in", quantity_delta=8, resulting_stock=8, performed_by=self.owner)
        Category.objects.create(store=self.other_store, name="Private Category")

    def authenticate(self, user):
        self.client.force_authenticate(user=user)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)

    def test_custom_email_jwt_login_and_me(self):
        response = self.client.post("/api/v1/auth/login/", {"email": "owner@example.test", "password": "a-secure-password"}, format="json")
        self.assertEqual(response.status_code, 200)
        self.assertIn("access", response.data)
        self.assertEqual(response.data["user"]["email"], self.owner.email)
        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {response.data['access']}", HTTP_X_STORE_ID=str(self.store.pk))
        me = self.client.get("/api/v1/auth/me/")
        self.assertEqual(me.status_code, 200)
        self.assertEqual(me.data["memberships"][0]["role"], "OWNER")

    def test_catalog_and_inventory_are_store_scoped(self):
        self.authenticate(self.owner)
        categories = self.client.get("/api/v1/categories/")
        products = self.client.get("/api/v1/products/")
        inventory = self.client.get("/api/v1/inventory/")
        movements = self.client.get("/api/v1/inventory/movements/")
        self.assertEqual(categories.data["count"], 1)
        self.assertEqual(categories.data["results"][0]["product_count"], 1)
        self.assertEqual(products.data["results"][0]["stock_quantity"], 8)
        self.assertEqual(inventory.data["results"][0]["current_stock"], 8)
        self.assertEqual(movements.data["count"], 1)
        response = self.client.get("/api/v1/products/", HTTP_X_STORE_ID=str(self.other_store.pk))
        self.assertEqual(response.data["count"], 0)

    def test_role_permissions_protect_writes_and_users(self):
        self.authenticate(self.cashier)
        denied = self.client.post("/api/v1/categories/", {"name": "New"}, format="json")
        self.assertEqual(denied.status_code, 403)
        self.assertEqual(self.client.get("/api/v1/users/").status_code, 403)
        self.authenticate(self.owner)
        created = self.client.post("/api/v1/categories/", {"name": "Bakery"}, format="json")
        self.assertEqual(created.status_code, 201)
        users = self.client.get("/api/v1/users/")
        self.assertEqual(users.data["count"], 3)

    def test_user_create_and_patch_match_store_membership_contract(self):
        self.authenticate(self.owner)
        created = self.client.post(
            "/api/v1/users/",
            {
                "email": "new-cashier@example.test",
                "full_name": "New Cashier",
                "password": "a-password-long-enough",
                "role": "CASHIER",
                "status": "active",
            },
            format="json",
        )
        self.assertEqual(created.status_code, 201)
        self.assertEqual(created.data["role"], "CASHIER")
        self.assertEqual(created.data["status"], "active")

        updated = self.client.patch(
            f"/api/v1/users/{created.data['id']}/",
            {"full_name": "Shift Lead", "role": "INVENTORY_STAFF", "status": "inactive"},
            format="json",
        )
        self.assertEqual(updated.status_code, 200)
        self.assertEqual(updated.data["full_name"], "Shift Lead")
        self.assertEqual(updated.data["role"], "INVENTORY_STAFF")
        self.assertEqual(updated.data["status"], "inactive")

        invalid = self.client.patch(
            f"/api/v1/users/{created.data['id']}/",
            {"role": "NOT_A_ROLE"},
            format="json",
        )
        self.assertEqual(invalid.status_code, 400)

    def test_product_category_must_belong_to_selected_store(self):
        self.authenticate(self.owner)
        other_category = Category.objects.get(store=self.other_store)
        response = self.client.post("/api/v1/products/", {"sku": "BAD", "name": "Bad", "selling_price": "1.00", "category_id": str(other_category.pk)}, format="json")
        self.assertEqual(response.status_code, 400)

    def test_new_product_has_visible_zero_stock_level(self):
        self.authenticate(self.owner)
        response = self.client.post(
            "/api/v1/products/",
            {
                "sku": "NEW-1",
                "name": "New Product",
                "selling_price": "1.25",
                "category_id": str(self.category.pk),
                "is_active": True,
            },
            format="json",
        )
        self.assertEqual(response.status_code, 201)
        rows = self.client.get("/api/v1/inventory/").data["results"]
        self.assertEqual(len(rows), 2)
        new_product = next(
            item for item in rows if item["product_id"] == response.data["id"]
        )
        self.assertEqual(new_product["current_stock"], 0)

    def test_database_rejects_negative_stock(self):
        with self.assertRaises(IntegrityError), transaction.atomic():
            StockLevel.objects.create(store=self.store, product=self.product, quantity=-1)


class BootstrapStoreCommandTests(TestCase):
    @patch("accounts.management.commands.bootstrap_store.getpass")
    @patch("builtins.input")
    def test_bootstrap_prompts_and_rerun_does_not_duplicate(self, mock_input, mock_getpass):
        mock_input.side_effect = [
            "Integration Store",
            "Integration Owner",
            "integration-owner@example.test",
        ] * 2
        mock_getpass.side_effect = ["Rf!Pos-Stage4B-Unique-93842", "Rf!Pos-Stage4B-Unique-93842"]

        call_command("bootstrap_store", verbosity=0)
        call_command("bootstrap_store", verbosity=0)

        owner = User.objects.get(email="integration-owner@example.test")
        self.assertEqual(owner.store_memberships.count(), 1)
        self.assertEqual(Store.objects.filter(slug="integration-store").count(), 1)
        self.assertTrue(owner.store_memberships.filter(role=StoreMembership.Role.OWNER).exists())

    @patch("accounts.management.commands.bootstrap_store.getpass")
    @patch("builtins.input")
    def test_bootstrap_refuses_existing_owner_without_changes(self, mock_input, mock_getpass):
        User.objects.create_user(
            email="existing-owner@example.test",
            password="existing-owner-password",
            full_name="Existing Owner",
        )
        mock_input.side_effect = [
            "New Store",
            "Existing",
            "existing-owner@example.test",
        ]

        with self.assertRaises(CommandError):
            call_command("bootstrap_store", verbosity=0)

        self.assertFalse(Store.objects.filter(slug="new-store").exists())
        mock_getpass.assert_not_called()
