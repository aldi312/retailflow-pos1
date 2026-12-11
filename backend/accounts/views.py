from rest_framework import generics
from rest_framework.permissions import IsAuthenticated
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer
from rest_framework_simplejwt.views import TokenObtainPairView
from .permissions import StoreRolePermission
from .serializers import MeSerializer, StoreUserCreateSerializer, UserSerializer
from .models import User

class RetailTokenSerializer(TokenObtainPairSerializer):
    def validate(self, attrs):
        data = super().validate(attrs)
        data["user"] = MeSerializer(self.user).data
        return data

class LoginView(TokenObtainPairView):
    serializer_class = RetailTokenSerializer

class MeView(generics.RetrieveAPIView):
    serializer_class = MeSerializer
    permission_classes = (IsAuthenticated,)
    def get_object(self): return self.request.user

class UserListCreateView(generics.ListCreateAPIView):
    permission_classes = (StoreRolePermission,)
    role_permissions = {"get": ("OWNER",), "post": ("OWNER",)}
    def get_queryset(self):
        return User.objects.filter(store_memberships__store=self.request.store).distinct().order_by("email")
    def get_serializer_class(self):
        return StoreUserCreateSerializer if self.request.method == "POST" else UserSerializer

class UserDetailView(generics.RetrieveUpdateAPIView):
    http_method_names = ("get", "patch", "head", "options")
    permission_classes = (StoreRolePermission,)
    role_permissions = {"get": ("OWNER",), "patch": ("OWNER",)}
    serializer_class = UserSerializer
    def get_queryset(self):
        return User.objects.filter(store_memberships__store=self.request.store).distinct()
