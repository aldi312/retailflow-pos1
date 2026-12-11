# RetailFlow POS API

Django REST Framework backend for the Flutter application. It implements identity, per-store membership, catalog, inventory operations, and SQLite-tested checkout/sales APIs.

## Requirements

- Python 3.12.13 (the project venv was created from `tools/uv-python/cpython-3.12.13-windows-x86_64-none/python.exe`)
- Dependencies in `requirements.txt`
- SQLite is the default for local checks and tests. PostgreSQL is the production target, but no PostgreSQL connection is claimed or required for these checks.

## PowerShell setup and run

```powershell
cd C:\path\to\retailflow-pos
if (-not (Test-Path .\backend\.env)) { Copy-Item .\backend\.env.example .\backend\.env }
if (-not (Test-Path .\backend\.venv\Scripts\Activate.ps1)) { throw 'backend/.venv is missing; create it with the project Python 3.12.13 first.' }
.\backend\.venv\Scripts\Activate.ps1
Set-Location .\backend
python manage.py migrate
python manage.py bootstrap_store
python manage.py runserver 127.0.0.1:8000
```

`bootstrap_store` interactively asks for the store name and OWNER name/email/password. It validates and confirms the password, creates no sample products or transactions, and refuses conflicting existing accounts/stores. Repeating it for the same store slug and active OWNER membership is a no-op. It never resets or deletes the database. **Do not run it until you intend to create that OWNER and store in the configured SQLite database.**

For Flutter Web development on port 5000, include `http://127.0.0.1:5000` in `CORS_ALLOWED_ORIGINS` in `backend/.env` before starting Django. Keep `DB_ENGINE=sqlite` and `SQLITE_PATH=db.sqlite3` for this local integration test. The OWNER can create store-scoped staff memberships through `POST /api/v1/users/`.

For production, set `DJANGO_DEBUG=false`, a strong unique `DJANGO_SECRET_KEY`, explicit `DJANGO_ALLOWED_HOSTS`, and `DB_ENGINE=postgresql` with the `DB_*` variables. The app refuses to start in non-debug mode with the development-only key. Do not commit `.env`.

## Tenant and permissions

Authenticated requests to store-scoped APIs must send `X-Store-ID: <store UUID>` when the user has multiple active memberships. If the user has exactly one active membership, that store is selected automatically. The server verifies membership and role on every request and scopes querysets to that store. Roles are `OWNER`, `CASHIER`, and `INVENTORY_STAFF`.

| Endpoint | Access | Notes |
| --- | --- | --- |
| `POST /api/v1/auth/login/` | Public | Email/password; returns access, refresh and nested user/memberships |
| `POST /api/v1/auth/refresh/` | Public | Simple JWT refresh |
| `GET /api/v1/auth/me/` | Authenticated | Current user and active store memberships |
| `/api/v1/categories/` | Authenticated member | GET all roles; POST/PUT/PATCH owner or inventory staff; DELETE owner |
| `/api/v1/products/` and `/{uuid}/` | Authenticated member | Same write roles; product list includes category and current store stock |
| `POST/DELETE /api/v1/products/{uuid}/image/` | OWNER | POST multipart field `image`, JPG/JPEG/PNG/WebP up to 5 MB; DELETE removes the stored image. Responses include absolute `image_url`. |
| `GET /api/v1/inventory/` | Authenticated member | Search and low-stock filter |
| `GET /api/v1/inventory/movements/` | Authenticated member | Read-only, newest first; includes before/after quantities, signed delta, reason, actor, store and timestamp |
| `POST /api/v1/inventory/adjustments/` | OWNER, INVENTORY_STAFF | Body: `product_id`, `type` (`stock_in`, `stock_out`, `adjustment`), nonzero integer `quantity`, nonblank `reason`; adjustment quantity is signed |
| `POST /api/v1/transactions/` | OWNER, CASHIER | Atomic checkout; requires the Flutter request fields and idempotency key |
| `GET /api/v1/transactions/` | OWNER, CASHIER | Store-scoped, paginated; filters `start_date`, `end_date`, `payment_status` |
| `GET /api/v1/transactions/{uuid}/` | OWNER, CASHIER | Store-scoped transaction with immutable line snapshots |
| `GET/POST /api/v1/users/` | OWNER | POST accepts email, full_name, password (minimum 10 characters), role (CASHIER or INVENTORY_STAFF), and optional status (active/inactive). Responses include store-scoped role/status. |
| `GET/PATCH /api/v1/users/{id}/` | OWNER | PATCH supports full_name, email, role, and status for the selected store membership. Password change is not supported. |

Dashboard, sales reports, store settings, password reset, and JWT logout/revocation endpoints are not implemented. Flutter API mode reports these gaps and does not fall back to mock data.

Product images are stored locally in `MEDIA_ROOT` (`backend/media/` by default) and served from `/media/` by Django only when `DEBUG=true`. Production deployments must configure their web server to serve the same media directory at `MEDIA_URL`; do not expose Django's development media serving in production. Product creation without an image remains supported, and initial stock continues to be recorded through Inventory.

List endpoints use page-number pagination. Product/catalog endpoints support search, filtering and ordering as declared by the viewsets.

## Inventory foundation

`StockLevel` has one row per store/product and a database nonnegative constraint. `StockMovement` records signed quantity deltas and resulting stock. Stock adjustment runs in `transaction.atomic`, locks the store-owned product and stock row, rejects negative results, and appends a movement in the same transaction. The response includes `before_stock`, `after_stock`, `resulting_stock`, signed `quantity_delta`, reason, actor, store and timestamp. `type` maps corrections and sale movements to Flutter-compatible `stock_in`/`stock_out`; `movement_type` retains the audit value `adjustment` or `sale`. PostgreSQL row-lock concurrency is not covered by SQLite tests.

## Checkout contract

`POST /api/v1/transactions/` accepts the Flutter body fields `idempotency_key`, `payment_method` (`cash`, `card`, `transfer`, `ewallet`), `amount_tendered`, optional `discount_amount`, and `items` (`product_id`, `quantity`). The `Idempotency-Key` header is also accepted; if both are present they must match. Client-supplied prices and totals are rejected. New transactions return 201; an identical replay returns the original serialized transaction with 200; reuse of a key with a different normalized payload returns 409.

The response matches Flutter's `TransactionRecord`: `id`, `receipt_number`, `cashier_name`, `items` (product ID/name, SKU, unit price, quantity and line total), subtotal, discount, tax, grand total, payment method/status, amount tendered, change due and timestamp. Product prices and stock are read from the database. The store's `tax_rate_percent` is persisted and used by checkout. **Flutter currently does not send its tax rate**, so its pre-checkout estimate/receipt settings can differ from the backend final total until store tax settings are aligned. Discount is accepted as a requested amount and validated to be between zero and subtotal; this stage adds no role-based discount ceiling. Non-cash methods are recorded as paid at cashier submission; there is no external card/transfer/e-wallet processor or settlement confirmation in this backend.

The database key is unique per store and cashier and stores a SHA-256 fingerprint. Product rows and stock rows are locked in deterministic product-ID order during checkout; sale header/items, stock deductions, SALE movements and idempotency record commit together. SQLite does not provide PostgreSQL-equivalent `select_for_update` semantics, so concurrent checkout behavior requires separate PostgreSQL verification.

## Store settings and sales reports

Store settings use the active membership selected by `X-Store-ID`:

- `GET /api/v1/settings/` reads the active store profile for any active store member.
- `PATCH /api/v1/settings/` updates `store_name`, `address`, `phone`, `email`, and `tax_rate_percent`; updates require the `OWNER` role.
- `store_name` is mapped to `Store.name`. Contact fields default to blank for existing stores; no example contact data is inserted.
- The contact fields require the additive migration `stores.0003_store_contact_details`.

Example PATCH body:

```json
{
  "store_name": "Toko RetailFlow",
  "address": "",
  "phone": "",
  "email": "",
  "tax_rate_percent": "0.00"
}
```

`GET /api/v1/reports/sales/?period=today|7d|30d` returns paid-only totals, transaction count, average order value, sold units, daily revenue points, and the ten best-selling products. `period=custom` requires inclusive `start_date` and `end_date` values in `YYYY-MM-DD` format and is limited to 366 days. All report queries use the request's active store and `Asia/Jakarta` local dates. Report transaction history is available through the existing paginated endpoint with the same dates and `payment_status=paid`, for example `/api/v1/transactions/?start_date=2026-12-01&end_date=2026-12-07&payment_status=paid`.

## Checks

```powershell
.\.venv\Scripts\python.exe manage.py check
.\.venv\Scripts\python.exe manage.py makemigrations --check --dry-run
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py test
```

Tests use Django's isolated SQLite test database. They do not demonstrate PostgreSQL connectivity.
