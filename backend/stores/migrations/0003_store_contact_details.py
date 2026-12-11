from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [("stores", "0002_store_tax_rate_percent")]

    operations = [
        migrations.AddField(
            model_name="store",
            name="address",
            field=models.TextField(blank=True, default=""),
        ),
        migrations.AddField(
            model_name="store",
            name="phone",
            field=models.CharField(blank=True, default="", max_length=40),
        ),
        migrations.AddField(
            model_name="store",
            name="email",
            field=models.EmailField(blank=True, default="", max_length=254),
        ),
    ]
