from accounts.permissions import StoreRolePermission

class CatalogRolePermission(StoreRolePermission):
    def has_permission(self, request, view):
        view.role_permissions = {
            "list": ("OWNER", "CASHIER", "INVENTORY_STAFF"),
            "retrieve": ("OWNER", "CASHIER", "INVENTORY_STAFF"),
            "create": ("OWNER", "INVENTORY_STAFF"),
            "update": ("OWNER", "INVENTORY_STAFF"),
            "partial_update": ("OWNER", "INVENTORY_STAFF"),
            "destroy": ("OWNER",),
            "image": ("OWNER",),
        }
        return super().has_permission(request, view)
