from io import BytesIO
from pathlib import Path
from urllib.parse import urlsplit
import uuid

from django.conf import settings
from django.test import TestCase, override_settings
from django.urls import resolve
from django.core.files.storage import default_storage
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image
from rest_framework.test import APIClient

from accounts.models import User
from inventory.models import StockLevel
from stores.models import Store, StoreMembership

from .models import Category, Product


class ProductCreateApiTests(TestCase):
    def setUp(self):
        self.store = Store.objects.create(name="Catalog Store", slug="catalog-store")
        self.owner = User.objects.create_user(
            email="catalog-owner@example.test",
            password="a-secure-password",
            full_name="Catalog Owner",
        )
        StoreMembership.objects.create(
            user=self.owner,
            store=self.store,
            role=StoreMembership.Role.OWNER,
        )
        self.category = Category.objects.create(
            store=self.store,
            name="Beverages",
        )
        self.client = APIClient()
        self.client.force_authenticate(user=self.owner)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)

    def test_owner_can_create_product_and_list_it_with_initial_zero_stock(self):
        response = self.client.post(
            "/api/v1/products/",
            {
                "name": "Tea",
                "sku": "TEA-1",
                "category_id": str(self.category.pk),
                "selling_price": "12.50",
                "is_active": True,
            },
            format="json",
        )

        self.assertEqual(response.status_code, 201, response.data)
        product = Product.objects.get(store=self.store, sku="TEA-1")
        stock = StockLevel.objects.get(store=self.store, product=product)
        self.assertEqual(stock.quantity, 0)
        self.assertEqual(str(response.data["id"]), str(product.pk))
        self.assertEqual(response.data["category_id"], str(self.category.pk))
        self.assertEqual(response.data["stock_quantity"], 0)

        listing = self.client.get("/api/v1/products/")
        self.assertEqual(listing.status_code, 200)
        self.assertIn(
            str(product.pk),
            {str(row["id"]) for row in listing.data["results"]},
        )


class ProductImageApiTests(TestCase):
    def setUp(self):
        self.store = Store.objects.create(name="Image Store", slug="image-store")
        self.owner = User.objects.create_user(
            email="image-owner@example.test",
            password="a-secure-password",
            full_name="Image Owner",
        )
        StoreMembership.objects.create(
            user=self.owner,
            store=self.store,
            role=StoreMembership.Role.OWNER,
        )
        self.category = Category.objects.create(store=self.store, name="Images")
        self.product = Product.objects.create(
            store=self.store,
            category=self.category,
            sku="IMAGE-1",
            name="Image Product",
            selling_price="5.00",
        )
        self.client = APIClient()
        self.client.force_authenticate(user=self.owner)
        self.client.defaults["HTTP_X_STORE_ID"] = str(self.store.pk)
        self.created_file_names = []
        self.addCleanup(self._remove_created_files)

    def _remove_created_files(self):
        for name in self.created_file_names:
            if default_storage.exists(name):
                default_storage.delete(name)

    def _png_upload(self):
        buffer = BytesIO()
        Image.new("RGB", (2, 2), color=(20, 80, 140)).save(buffer, format="PNG")
        filename = f"product-{uuid.uuid4().hex}.png"
        return SimpleUploadedFile(
            filename,
            buffer.getvalue(),
            content_type="image/png",
        )

    def test_owner_can_upload_read_and_delete_product_image(self):
        response = self.client.post(
            f"/api/v1/products/{self.product.pk}/image/",
            {"image": self._png_upload()},
            format="multipart",
        )

        self.assertEqual(response.status_code, 200, response.data)
        self.product.refresh_from_db()
        self.assertTrue(self.product.image)
        self.created_file_names.append(self.product.image.name)
        self.assertTrue(default_storage.exists(self.product.image.name))
        self.assertTrue(response.data["image_url"].startswith("http://"))

        image_path = urlsplit(response.data["image_url"]).path
        media_route = resolve(image_path)
        resolved_file = Path(settings.MEDIA_ROOT) / media_route.kwargs["path"]
        storage_file = Path(default_storage.path(self.product.image.name))
        self.assertEqual(resolved_file.resolve(), storage_file.resolve())
        with override_settings(DEBUG=True):
            image_response = self.client.get(image_path)
        self.assertEqual(
            image_response.status_code,
            200,
        )
        self.assertEqual(image_response["Content-Type"], "image/png")
        image_bytes = b"".join(image_response.streaming_content)
        image_response.close()
        self.assertGreater(len(image_bytes), 0)

        with self.captureOnCommitCallbacks(execute=True):
            delete_response = self.client.delete(
                f"/api/v1/products/{self.product.pk}/image/"
            )
        self.assertEqual(delete_response.status_code, 200)
        self.assertIsNone(delete_response.data["image_url"])
        self.assertFalse(default_storage.exists(self.product.image.name))

    def test_invalid_image_is_rejected_without_saving_a_file(self):
        response = self.client.post(
            f"/api/v1/products/{self.product.pk}/image/",
            {
                "image": SimpleUploadedFile(
                    "not-an-image.png",
                    b"not a valid image",
                    content_type="image/png",
                )
            },
            format="multipart",
        )

        self.assertEqual(response.status_code, 400)
        self.product.refresh_from_db()
        self.assertFalse(self.product.image)

    def test_owner_cannot_upload_image_for_another_store_product(self):
        other_store = Store.objects.create(name="Other Image Store", slug="other-image-store")
        other_category = Category.objects.create(store=other_store, name="Other")
        other_product = Product.objects.create(
            store=other_store,
            category=other_category,
            sku="OTHER-IMAGE-1",
            name="Other Store Product",
            selling_price="5.00",
        )

        response = self.client.post(
            f"/api/v1/products/{other_product.pk}/image/",
            {"image": self._png_upload()},
            format="multipart",
        )

        self.assertEqual(response.status_code, 404)

    def test_cashier_cannot_upload_product_image(self):
        cashier = User.objects.create_user(
            email="image-cashier@example.test",
            password="a-secure-password",
            full_name="Image Cashier",
        )
        StoreMembership.objects.create(
            user=cashier,
            store=self.store,
            role=StoreMembership.Role.CASHIER,
        )
        self.client.force_authenticate(user=cashier)

        response = self.client.post(
            f"/api/v1/products/{self.product.pk}/image/",
            {"image": self._png_upload()},
            format="multipart",
        )

        self.assertEqual(response.status_code, 403)
        self.product.refresh_from_db()
        self.assertFalse(self.product.image)
