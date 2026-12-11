from django.utils.dateparse import parse_date
from rest_framework import generics, status
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import SaleTransaction
from .permissions import SalesRolePermission
from .serializers import CheckoutInputSerializer, SaleTransactionSerializer
from .services import create_sale


class TransactionListView(generics.ListAPIView):
    permission_classes = (IsAuthenticated, SalesRolePermission)
    serializer_class = SaleTransactionSerializer

    def post(self, request):
        serializer = CheckoutInputSerializer(data=request.data, context={"request": request})
        serializer.is_valid(raise_exception=True)
        sale, replay = create_sale(store=request.store, cashier=request.user, payload=serializer.validated_data)
        sale = SaleTransaction.objects.prefetch_related("items").get(pk=sale.pk)
        return Response(SaleTransactionSerializer(sale).data, status=status.HTTP_200_OK if replay else status.HTTP_201_CREATED)

    def get_queryset(self):
        queryset = SaleTransaction.objects.filter(store=self.request.store).prefetch_related("items")
        start_raw = self.request.query_params.get("start_date")
        end_raw = self.request.query_params.get("end_date")
        status_value = self.request.query_params.get("payment_status")
        if start_raw:
            start = parse_date(start_raw)
            if start is None:
                raise ValidationError({"start_date": "Use YYYY-MM-DD."})
            queryset = queryset.filter(created_at__date__gte=start)
        if end_raw:
            end = parse_date(end_raw)
            if end is None:
                raise ValidationError({"end_date": "Use YYYY-MM-DD."})
            queryset = queryset.filter(created_at__date__lte=end)
        if status_value:
            if status_value not in SaleTransaction.PaymentStatus.values:
                raise ValidationError({"payment_status": "Unsupported payment status."})
            queryset = queryset.filter(payment_status=status_value)
        return queryset


class TransactionDetailView(generics.RetrieveAPIView):
    permission_classes = (IsAuthenticated, SalesRolePermission)
    serializer_class = SaleTransactionSerializer
    queryset = SaleTransaction.objects.prefetch_related("items")

    def get_queryset(self):
        return self.queryset.filter(store=self.request.store)
