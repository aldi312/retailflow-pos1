from django.urls import include, path
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenRefreshView
from accounts.views import LoginView, MeView, UserDetailView, UserListCreateView
from catalog.views import CategoryViewSet, ProductViewSet
from inventory.views import InventoryListView, MovementListView, StockAdjustmentView
from sales.views import TransactionDetailView, TransactionListView
from sales.report_views import SalesReportView
from stores.views import StoreSettingsView

router = DefaultRouter()
router.register("categories", CategoryViewSet, basename="category")
router.register("products", ProductViewSet, basename="product")

urlpatterns = [
    path("auth/login/", LoginView.as_view(), name="token_obtain_pair"),
    path("auth/refresh/", TokenRefreshView.as_view(), name="token_refresh"),
    path("auth/me/", MeView.as_view(), name="auth_me"),
    path("settings/", StoreSettingsView.as_view(), name="store_settings"),
    path("reports/sales/", SalesReportView.as_view(), name="sales_report"),
    path("inventory/", InventoryListView.as_view(), name="inventory"),
    path("inventory/movements/", MovementListView.as_view(), name="inventory_movements"),
    path("inventory/adjustments/", StockAdjustmentView.as_view(), name="inventory_adjustments"),
    path("transactions/", TransactionListView.as_view(), name="transactions"),
    path("transactions/<uuid:pk>/", TransactionDetailView.as_view(), name="transaction_detail"),
    path("users/", UserListCreateView.as_view(), name="users"),
    path("users/<int:pk>/", UserDetailView.as_view(), name="user_detail"),
    path("", include(router.urls)),
]
