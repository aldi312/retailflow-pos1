from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.permissions import StoreRolePermission

from .serializers import StoreSettingsSerializer


class StoreSettingsView(APIView):
    permission_classes = (IsAuthenticated, StoreRolePermission)
    role_permissions = {
        "get": ("OWNER", "CASHIER", "INVENTORY_STAFF"),
        "patch": ("OWNER",),
        "put": ("OWNER",),
    }

    def get(self, request):
        return Response(StoreSettingsSerializer(request.store).data)

    def patch(self, request):
        serializer = StoreSettingsSerializer(
            request.store, data=request.data, partial=True
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    def put(self, request):
        serializer = StoreSettingsSerializer(request.store, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)
