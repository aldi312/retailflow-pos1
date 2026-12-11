from accounts.permissions import StoreRolePermission

class InventoryReadPermission(StoreRolePermission):
    def has_permission(self, request, view):
        view.role_permissions = {"default": ("OWNER", "CASHIER", "INVENTORY_STAFF")}
        return super().has_permission(request, view)

class InventoryAdjustmentPermission(StoreRolePermission):
    def has_permission(self, request, view):
        view.role_permissions = {"default": (), "post": ("OWNER", "INVENTORY_STAFF")}
        return super().has_permission(request, view)
