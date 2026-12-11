from accounts.permissions import StoreRolePermission


class SalesRolePermission(StoreRolePermission):
    def has_permission(self, request, view):
        view.role_permissions = {
            "get": ("OWNER", "CASHIER"),
            "post": ("OWNER", "CASHIER"),
        }
        return super().has_permission(request, view)
