from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.permissions import StoreRolePermission

from .reporting import build_sales_report, resolve_report_range


class SalesReportView(APIView):
    permission_classes = (IsAuthenticated, StoreRolePermission)
    role_permissions = {"get": ("OWNER", "CASHIER")}

    def get(self, request):
        period, start, end = resolve_report_range(request.query_params)
        data = build_sales_report(store=request.store, start=start, end=end)
        data["period"] = period
        return Response(data)
