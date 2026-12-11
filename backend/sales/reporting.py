from datetime import timedelta
from decimal import Decimal
from zoneinfo import ZoneInfo

from django.conf import settings
from django.db.models import Sum
from django.db.models.functions import TruncDate
from django.utils import timezone
from django.utils.dateparse import parse_date
from rest_framework.exceptions import ValidationError

from .models import SaleTransaction, SaleTransactionItem


def resolve_report_range(params):
    period = params.get("period", "7d")
    today = timezone.localdate()
    if period == "today":
        return period, today, today
    if period == "7d":
        return period, today - timedelta(days=6), today
    if period == "30d":
        return period, today - timedelta(days=29), today
    if period != "custom":
        raise ValidationError({"period": "Use today, 7d, 30d, or custom."})

    start = parse_date(params.get("start_date", ""))
    end = parse_date(params.get("end_date", ""))
    errors = {}
    if start is None:
        errors["start_date"] = "Required for custom period; use YYYY-MM-DD."
    if end is None:
        errors["end_date"] = "Required for custom period; use YYYY-MM-DD."
    if errors:
        raise ValidationError(errors)
    if start > end:
        raise ValidationError({"end_date": "Must be on or after start_date."})
    if (end - start).days > 365:
        raise ValidationError({"end_date": "Custom reports are limited to 366 days."})
    return period, start, end


def build_sales_report(*, store, start, end):
    transactions = SaleTransaction.objects.filter(
        store=store,
        payment_status=SaleTransaction.PaymentStatus.PAID,
        created_at__date__gte=start,
        created_at__date__lte=end,
    )
    aggregate = transactions.aggregate(total_revenue=Sum("grand_total"))
    count = transactions.count()
    revenue = aggregate["total_revenue"] or Decimal("0.00")
    average = (revenue / count).quantize(Decimal("0.01")) if count else Decimal("0.00")

    tz = ZoneInfo(settings.TIME_ZONE)
    daily = {
        row["day"]: row["revenue"] or Decimal("0.00")
        for row in transactions.annotate(
            day=TruncDate("created_at", tzinfo=tz)
        ).values("day").annotate(revenue=Sum("grand_total"))
    }
    series = []
    cursor = start
    while cursor <= end:
        series.append(
            {"date": cursor.isoformat(), "label": cursor.strftime("%d/%m"), "revenue": daily.get(cursor, Decimal("0.00"))}
        )
        cursor += timedelta(days=1)

    item_filter = SaleTransactionItem.objects.filter(transaction__in=transactions)
    units_sold = item_filter.aggregate(total=Sum("quantity"))["total"] or 0
    best_sellers = list(
        item_filter.values("product_id", "product_name", "sku")
        .annotate(units_sold=Sum("quantity"), revenue=Sum("line_total"))
        .order_by("-units_sold", "-revenue", "product_name")[:10]
    )

    return {
        "start_date": start.isoformat(),
        "end_date": end.isoformat(),
        "total_revenue": revenue,
        "total_transactions": count,
        "average_order_value": average,
        "units_sold": units_sold,
        "revenue_series": series,
        "best_selling_products": best_sellers,
    }
