from rest_framework.permissions import BasePermission
from stores.models import StoreMembership

class StoreRolePermission(BasePermission):
    def has_permission(self, request, view):
        if not request.user or not request.user.is_authenticated:
            return False
        store_id = request.headers.get("X-Store-ID")
        memberships = StoreMembership.objects.filter(user=request.user, is_active=True).select_related("store")
        if store_id:
            membership = memberships.filter(store_id=store_id).first()
        else:
            membership = memberships.first() if memberships.count() == 1 else None
        if not membership:
            return False
        request.store = membership.store
        request.store_membership = membership
        roles = getattr(view, "role_permissions", {})
        action = getattr(view, "action", None) or request.method.lower()
        allowed = roles.get(action, roles.get("default", ("OWNER",)))
        return membership.role in allowed
