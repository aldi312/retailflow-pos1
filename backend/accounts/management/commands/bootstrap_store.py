from getpass import getpass

from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError
from django.core.management.base import BaseCommand, CommandError
from django.core.validators import validate_email
from django.db import IntegrityError, transaction
from django.utils.text import slugify

from accounts.models import User
from stores.models import Store, StoreMembership


class Command(BaseCommand):
    help = "Interactively create the first store and OWNER without sample data."

    def handle(self, *args, **options):
        self.stdout.write("Create the initial RetailFlow store and OWNER account.")
        store_name = input("Store name: ").strip()
        owner_name = input("OWNER full name: ").strip()
        owner_email = input("OWNER email: ").strip().lower()

        if not store_name:
            raise CommandError("Store name is required.")
        if not owner_name:
            raise CommandError("OWNER name is required.")
        try:
            validate_email(owner_email)
        except ValidationError as error:
            raise CommandError("Enter a valid OWNER email address.") from error

        slug = slugify(store_name)[:180]
        if not slug:
            raise CommandError("Store name must produce a valid store slug.")

        existing_store = Store.objects.filter(slug=slug).first()
        existing_owner = User.objects.filter(email=owner_email).first()
        if existing_store and existing_owner:
            membership = StoreMembership.objects.filter(
                store=existing_store,
                user=existing_owner,
                role=StoreMembership.Role.OWNER,
                is_active=True,
            ).first()
            if membership:
                self.stdout.write(
                    self.style.SUCCESS(
                        f"No changes: {owner_email} is already OWNER of "
                        f"{existing_store.name} ({existing_store.pk})."
                    )
                )
                return

        if existing_store:
            raise CommandError(
                f"Store slug '{slug}' already exists without this OWNER membership; "
                "no changes were made."
            )
        if existing_owner:
            raise CommandError(
                f"OWNER email '{owner_email}' already exists; no changes were made."
            )

        password = getpass("OWNER password (minimum 10 characters): ")
        confirmation = getpass("Confirm OWNER password: ")
        if password != confirmation:
            raise CommandError("Passwords do not match; no changes were made.")

        owner = User(email=owner_email, full_name=owner_name)
        try:
            validate_password(password, user=owner)
        except ValidationError as error:
            raise CommandError(" ".join(error.messages)) from error

        try:
            with transaction.atomic():
                # Repeat uniqueness checks inside the transaction so a concurrent
                # bootstrap cannot silently create a second store or account.
                if Store.objects.filter(slug=slug).exists():
                    raise CommandError(f"Store slug '{slug}' already exists.")
                if User.objects.filter(email=owner_email).exists():
                    raise CommandError(f"OWNER email '{owner_email}' already exists.")
                store = Store.objects.create(name=store_name, slug=slug)
                owner.set_password(password)
                owner.save()
                StoreMembership.objects.create(
                    user=owner,
                    store=store,
                    role=StoreMembership.Role.OWNER,
                    is_active=True,
                )
        except IntegrityError as error:
            raise CommandError(
                "The store or OWNER was created concurrently; no duplicate was added."
            ) from error

        self.stdout.write(
            self.style.SUCCESS(
                f"Created store {store.name} ({store.pk}) and OWNER account {owner.email}."
            )
        )
