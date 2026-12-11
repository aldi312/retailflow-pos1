# RetailFlow POS — Flutter Web

Flutter Web frontend using Flutter, Riverpod, GoRouter, and Dio. The repository root also contains the separate React/Vite prototype; Flutter runs from this directory.

## Run in mock mode

```powershell
cd retailflow_pos
flutter pub get
flutter run -d chrome --dart-define=USE_MOCK_DATA=true --dart-define=APP_ENV=demo
```

Mock mode is labeled in the app and uses only the existing mock repositories.

## Run against Django REST Framework

Start the backend from a second PowerShell window:

```powershell
cd ..\backend
.\.venv\Scripts\python.exe manage.py runserver 127.0.0.1:8000
```

Set the Django `.env` `CORS_ALLOWED_ORIGINS` to include the origin printed by Flutter's local web server. The sample `.env.example` includes common Flutter ports 5000 and 8080.

Then run Flutter in explicit API mode:

```powershell
cd ..\retailflow_pos
flutter run -d chrome `
  --dart-define=USE_MOCK_DATA=false `
  --dart-define=API_BASE_URL=http://127.0.0.1:8000 `
  --dart-define=APP_ENV=local-api
```

`USE_MOCK_DATA` selects the repository set at build/run time. The app displays `API MODE` when false. API failures remain visible; it never falls back to mock data. API mode uses the entered Django credentials and requires an active store membership.

## Verified API contracts

Requests use `Authorization: Bearer <access>` after login. Store-scoped requests also send `X-Store-ID` for the selected active membership. The store picker appears for users with multiple memberships; switching is blocked while a sale is in progress or has an uncertain result.

| Flutter feature | Django endpoint(s) |
| --- | --- |
| Sign-in / profile | `POST /api/v1/auth/login/`, `GET /api/v1/auth/me/`, `POST /api/v1/auth/refresh/` |
| Products | `GET/POST /api/v1/products/`, `GET/PUT/PATCH/DELETE /api/v1/products/{id}/` |
| Categories | `GET/POST /api/v1/categories/`, detail routes for update/delete |
| Inventory | `GET /api/v1/inventory/`, `GET /api/v1/inventory/movements/`, `POST /api/v1/inventory/adjustments/` |
| Staff | `GET/POST /api/v1/users/`, `GET/PATCH /api/v1/users/{id}/` |
| Checkout/history/receipt | `POST/GET /api/v1/transactions/`, `GET /api/v1/transactions/{id}/` |

Checkout sends item `product_id` and `quantity`, payment method, amount tendered, optional discount, and the same idempotency key in both the request body and `Idempotency-Key` header. Flutter does not send product prices, taxes, or totals. The Django server calculates and returns the final receipt values. Network/5xx uncertainty retains the exact request and key for retry.

## Current API limitations

The current backend has no dashboard, reports, store settings, password reset, or logout endpoint. Their API repositories return the server error in API mode; they do not use mock data. Logout clears the local session because no server token-revocation endpoint exists. The browser currently persists JWTs using `shared_preferences` (browser local storage); production hardening should move refresh tokens to an HttpOnly Secure cookie supported by the backend.

The Django product contract stores SKU, name, selling price, category, and active status. API mode hides fields not supported by the backend (barcode, cost price, description, low-stock threshold, and initial stock); stock is recorded through Inventory. Django currently does not expose store currency/tax settings to Flutter; checkout totals remain backend-authoritative, while the pre-checkout estimate uses zero tax until that contract exists. Card, transfer, and e-wallet values are recorded by the backend as paid without an external payment processor.

User create supports CASHIER and INVENTORY_STAFF memberships. Password edits are not supported by the current endpoint; the Flutter API repository rejects them explicitly. Product create with nonzero initial stock is rejected so the product is not silently saved without the requested opening stock.

## Verify Flutter

```powershell
dart format lib test --set-exit-if-changed
flutter analyze
flutter test
flutter build web
```

`test/drf_contract_test.dart` uses a controlled HTTP adapter for request/response contracts; it is not proof of a live server connection. Backend Django tests use SQLite and real Django REST Framework views/ORM in an isolated test database.
