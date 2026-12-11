from rest_framework import serializers
from stores.models import StoreMembership
from .models import User

class UserSerializer(serializers.ModelSerializer):
    role = serializers.ChoiceField(choices=StoreMembership.Role.choices, required=False)
    status = serializers.ChoiceField(
        choices=(("active", "Active"), ("inactive", "Inactive")),
        required=False,
    )

    class Meta:
        model = User
        fields = ("id", "email", "full_name", "is_active", "role", "status")
        read_only_fields = ("id",)

    def _membership(self, user):
        request = self.context.get("request")
        store = getattr(request, "store", None)
        if store is None:
            return None
        return user.store_memberships.filter(store=store).first()

    def to_representation(self, instance):
        membership = self._membership(instance)
        return {
            "id": instance.pk,
            "email": instance.email,
            "full_name": instance.full_name,
            "is_active": instance.is_active,
            "role": membership.role if membership else None,
            "status": "active" if membership and membership.is_active else "inactive",
        }

    def update(self, instance, validated_data):
        role = validated_data.pop("role", None)
        status_value = validated_data.pop("status", None)
        instance = super().update(instance, validated_data)
        membership = self._membership(instance)
        if membership:
            if role is not None:
                membership.role = role
            if status_value is not None:
                membership.is_active = status_value == "active"
            membership.save(update_fields=("role", "is_active"))
        return instance

class MeSerializer(serializers.ModelSerializer):
    memberships = serializers.SerializerMethodField()
    class Meta:
        model = User
        fields = ("id", "email", "full_name", "memberships")
    def get_memberships(self, user):
        return [{"store_id": str(m.store_id), "store_name": m.store.name, "role": m.role} for m in user.store_memberships.select_related("store").filter(is_active=True)]

class StoreUserCreateSerializer(serializers.Serializer):
    email = serializers.EmailField()
    full_name = serializers.CharField(max_length=180)
    password = serializers.CharField(write_only=True, min_length=10)
    role = serializers.ChoiceField(choices=("CASHIER", "INVENTORY_STAFF"))
    status = serializers.ChoiceField(
        choices=(("active", "Active"), ("inactive", "Inactive")),
        required=False,
        default="active",
    )
    def create(self, validated_data):
        from stores.models import StoreMembership
        request = self.context["request"]
        store = request.store
        user, created = User.objects.get_or_create(email=validated_data["email"], defaults={"full_name": validated_data["full_name"]})
        if created:
            user.set_password(validated_data["password"])
            user.save(update_fields=["password"])
        StoreMembership.objects.update_or_create(
            user=user,
            store=store,
            defaults={
                "role": validated_data["role"],
                "is_active": validated_data.get("status", "active") == "active",
            },
        )
        return user

    def to_representation(self, instance):
        return UserSerializer(instance, context=self.context).data
