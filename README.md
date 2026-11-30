# merchandise

Raj Silver Industries business management app with a Flutter client and Laravel REST API for inventory, production, workforce, purchasing, sales, finance, and reporting workflows.

## Current implementation status

The repository began as a Flutter UI prototype. The current implementation adds a Laravel 13 API foundation, Sanctum token authentication and password reset, user and role administration, permission catalog, append-only audit logging, business profile and per-user preferences, inventory categories and a stock movement ledger, customer and supplier directories and account histories, employee records, daily attendance, leave requests and review, production jobs/material workflows, sales orders with draft/confirm/cancel/invoice transitions, sales bills with customer payments, purchase orders with draft/order/receive transitions and supplier payments, finance summaries, expenses and unified payment/expense history, and per-user notifications. Flutter authentication, business settings, inventory, customers/suppliers, workforce, attendance, leave, production, sales orders/invoices, purchase orders/receipts, finance, notifications, and user/role administration use the API. Temporary API failures retain the saved token and offer a retry; expired 401 sessions clear secure storage and return the app to sign-in.

Invoice PDF and report CSV/PDF exports are available on Android and iOS. PDFs embed licensed Roboto fonts with a Devanagari fallback, and financial values use the Indian rupee symbol. Android saves exports to Downloads; iOS opens the system share sheet so users can save or send them. Reports query inventory, production, sales, purchases, customers, suppliers, employee attendance, and financial records with date filters and module permissions. Customer and supplier profiles show permitted transaction history and outstanding balances. Leave submissions notify active reviewers; approval or rejection notifies the linked employee account when it can view notifications. Stock crossing a positive reorder level notifies active inventory viewers. Assigned employees with notification access receive production assignment, job status, and blocked/completed stage alerts. See [the baseline analysis](docs/PROJECT_ANALYSIS.md) and [API coverage](docs/API.md) before using this as a business system.

The dashboard intentionally has no live silver rate or live-rate widget.

## Architecture

- **Flutter:** `lib/main.dart` configures dependencies, authentication, and app themes. The permission-aware navigation shell is in `lib/core/app_shell.dart` and switches from bottom navigation on phones to a navigation rail at tablet widths (840 logical pixels and above). Sign-in, dashboard, menu, settings, help, and connected workflows live in `lib/features/`; shared HTTP, token, authentication, theme, shell, and widget code is under `lib/core/`. The older parallel files in `lib/Screens/` remain as inactive visual prototypes and are not routed by the app.
- **Backend:** `backend/` is a Laravel 13 API project. It separates Form Requests, policies, controllers, resources, middleware, models, services, migrations, seeders, model factories, and feature tests. The development seeder creates access roles, permissions, inventory categories, and the demo administrator; operational stock and payment history is created through business workflows.
- **Database:** MySQL stores users, roles, permissions, business settings, per-user preferences, append-only audit logs, inventory and stock movements, customers, suppliers, employees, attendance, leave requests, production jobs and history, sales orders, sales bills, bill lines, and customer payments. Production and sales stock issues/returns/output use the inventory movement ledger. Orders retain their item and price snapshots; stock only moves when an order is invoiced. Salary fields use decimal columns and are returned only to authorized users.
- **Authentication:** Laravel Sanctum issues bearer tokens. Flutter stores the token with `flutter_secure_storage`. Temporary API outages retain the saved token and offer a retry; expired 401 sessions clear it. Laravel policies authorize record operations across business modules; permission middleware gates singleton and query actions, and sensitive fields remain filtered server-side.

## Prerequisites

- Flutter SDK with Dart 3.12.2 or newer
- PHP 8.3 or newer for Laravel 13
- Composer 2
- MySQL 8.0+
- PHP extensions: Ctype, cURL, DOM, Fileinfo, Filter, Hash, Mbstring, OpenSSL, PDO with `pdo_mysql`, Session, Tokenizer, XML, and Zip (or an available `unzip` utility for Composer)
- Android Studio and Android SDK for Android builds
- macOS with Xcode and CocoaPods for iOS builds

Laravel 13 requires PHP 8.3. This is within the requested PHP 8.2+ range and keeps the backend on a currently supported Laravel release. See the [Laravel 13 release policy](https://laravel.com/framework/docs/13.x/releases).

## Flutter setup

From the repository root:

```powershell
flutter pub get
flutter analyze
flutter test
```

  To verify the Flutter Dio client against a running Laravel API, start the API and run this opt-in test from the
  repository root (the test uses the configured `API_BASE_URL` and stubs only secure token storage):

  ```powershell
  flutter test --dart-define=RUN_API_INTEGRATION=true --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 test/api_client_live_integration_test.dart
  ```

  This checks host-to-API connectivity. It does not verify an Android emulator route; use the emulator launcher below
  for that device check.

Start an Android emulator or connect an Android phone with USB debugging enabled and authorized. Confirm `adb devices -l` lists the target as `device`. If no emulator appears, create an AVD and install a system image in Android Studio's **Tools > Device Manager**. Run the repository helper from the project root. It applies ADB reverse and launches Flutter using the forwarded loopback URL; this works for emulators and USB-connected phones:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-android-emulator.ps1 -AdbPath "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" -FlutterPath 'C:\dartsdk\flutter\bin\flutter.bat'
```

The helper requires one authorized Android target, an installed Flutter SDK, and a healthy API at `127.0.0.1:8000`. If more than one target is connected, choose the intended target with `-DeviceId`, for example `-DeviceId emulator-5554` or `-DeviceId '<phone-serial-from-adb-devices>'`. Replace the example Flutter path if Flutter is installed elsewhere. The ADB reverse mapping is recreated when the helper runs; run it again after reconnecting the device. The direct `http://10.0.2.2:8000/api/v1` URL works only from an emulator. On a USB phone, the helper launches with `http://127.0.0.1:8000/api/v1` and forwards that port over ADB.

For a physical device, use the development computer's reachable LAN IP, for example `http://192.168.1.20:8000/api/v1`, and allow the server port through the local firewall. For web builds, set `CORS_ALLOWED_ORIGINS` in the backend environment to the actual client origin. Use HTTPS for non-local environments.

### iOS build setup (macOS)

After installing Xcode and CocoaPods, resolve Flutter packages and install the iOS pods:

```sh
flutter pub get
cd ios
pod install
cd ..
flutter build ios --no-codesign
```

Sign App Store releases with the business's Apple development team in Xcode. Invoice and report PDFs/CSVs use the iOS share sheet for saving, printing, or sending.

Android debug builds allow local HTTP for development. Release builds should use HTTPS; the debug-only HTTP allowance is not included in release manifests.

### If sign-in says the server timed out

The URL `10.0.2.2` is the Android emulator's route to the development computer. It does not start Laravel. First configure the development database and start the server from `backend/`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\start-dev-server.ps1
```

If PHP is installed by Laragon and is not on `PATH`, pass the full `php.exe` path, for example:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\start-dev-server.ps1 -PhpPath 'F:\laragon\bin\php\php-8.3.36-Win32-vs16-x64\php.exe'
```

The script checks for PHP, installed Composer dependencies, `backend/.env`, and an available port before starting Laravel on all network interfaces. It does not migrate or seed the database. Keep its terminal open. If you have not prepared the backend yet, follow [Laravel and MySQL setup](#laravel-and-mysql-setup) first.

In another terminal, confirm port 8000 is listening with `Test-NetConnection 127.0.0.1 -Port 8000`, then open `http://127.0.0.1:8000/api/v1/health`. It should return `200` and show both the API and database as `ok`. A `503` means Laravel is reachable but its configured database is unavailable. On the emulator, open `http://10.0.2.2:8000/api/v1/health`; a JSON response with both values set to `ok` confirms the direct device route. Return to the app and retry sign-in. If the host check succeeds but the emulator URL times out, use `run-android-emulator.ps1`; it applies ADB reverse and starts Flutter on the forwarded loopback URL. Confirm the device is authorized with `adb devices -l`.

For a physical phone, find the computer's Wi-Fi IPv4 address with `ipconfig` and use it in the app build, for example `flutter run --dart-define=API_BASE_URL=http://192.168.1.7:8000/api/v1`. Connect the phone and computer to the same reachable network. If the health URL works on the computer but times out on the device, check the active Windows firewall profile with `netsh advfirewall show currentprofile`. On a trusted private network, allow inbound TCP port 8000 in the **Private** profile. For an unmanaged Windows machine, an administrator can add a narrowly scoped development rule from elevated PowerShell:

```powershell
New-NetFirewallRule -DisplayName 'Raj Silver API (development)' -Direction Inbound -Action Allow -Protocol TCP -LocalPort 8000 -Profile Private
```

Do not enable this development port on a Public network. If `LocalFirewallRules` is managed by Group Policy, a local exception cannot override that policy; ask the network administrator to allow TCP 8000 for the trusted development network. The server must remain running in the terminal started by `start-dev-server.ps1`. The demo login is case-sensitive: `admin@rajsilver.local` / `ChangeMe-RS-2026!`.

For USB development on this Windows checkout, connect the phone with USB debugging enabled and authorized, then select **Raj Silver Industries — USB phone** in VS Code's Run and Debug panel and press F5. The pre-launch task starts the existing Laragon MySQL/API services when needed, establishes ADB reverse, and builds the app with the phone's loopback API URL. It does not migrate, seed, or reset the database. This configuration targets the connected development phone; update its serial in `.vscode/launch.json` and `.vscode/tasks.json` if the phone changes.

To start the same flow from PowerShell instead of VS Code, run this from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run-android-usb.ps1 -DeviceId '<phone-serial-from-adb-devices>'
```

The USB helper starts MySQL and Laravel in the background only when they are stopped, runs `adb reverse tcp:8000 tcp:8000`, and launches Flutter with `API_BASE_URL=http://127.0.0.1:8000/api/v1`. Check `.tmp/usb-api.stderr.log` if Laravel fails to become healthy. Run the helper again after reconnecting the phone. If installing an APK manually, build it with the same `--dart-define` value and set up the reverse mapping first.

## Laravel and MySQL setup

Run these commands from `backend/`. Create a new development database first; the migration command below only adds schema and does not drop existing tables.

```powershell
composer install
Copy-Item .env.example .env
php artisan key:generate
```

Create a local MySQL database and configure `DB_DATABASE`, `DB_USERNAME`, and `DB_PASSWORD` in `backend/.env`. Then run:

```powershell
php artisan migrate
php artisan db:seed
php artisan serve --host=0.0.0.0 --port=8000
```

The seed command refuses to create default development data in `APP_ENV=production`. In local mode it creates the roles, permissions, starter inventory categories, and a demo admin.

### Development login

- Email: `admin@rajsilver.local`
- Password: `ChangeMe-RS-2026!`

These credentials are for a local development database only. Set `DEMO_ADMIN_PASSWORD` to a private development value before seeding shared environments. Never use the demo password in production; production seeders skip the development account.

## Implemented API routes

All routes are JSON and use the `/api/v1` prefix. Protected routes require `Authorization: Bearer <token>`.

| Method | Path | Access |
| --- | --- | --- |
| GET | `/health` | Public API and database readiness check |
| POST | `/login` | Public, rate limited |
| POST | `/forgot-password` | Public, rate limited |
| POST | `/reset-password` | Public, rate limited |
| GET | `/me` | Authenticated |
| POST | `/logout` | Authenticated |
| POST | `/change-password` | Authenticated, current password required |
| GET | `/dashboard` | `dashboard.view` |
| GET | `/reports/{type}?from=YYYY-MM-DD&to=YYYY-MM-DD` | `reports.view` plus access to the report’s module |
| GET | `/users` | `users.view` or `users.manage` |
| POST | `/users` | `users.manage` |
| GET | `/users/{id}` | `users.view` or `users.manage` |
| PUT, DELETE | `/users/{id}` | `users.manage` |
| GET | `/roles` | `roles.view`, `roles.manage`, or `users.manage` |
| GET | `/permissions` | `roles.view` or `roles.manage` |
| POST | `/roles` | `roles.manage` |
| GET | `/roles/{id}` | `roles.view` or `roles.manage` |
| PUT, DELETE | `/roles/{id}` | `roles.manage` |
| GET | `/settings/business-profile` | `settings.view` or `settings.manage` |
| PUT | `/settings/business-profile` | `settings.manage` |
| GET, PUT | `/settings/preferences` | Authenticated user, own preferences only |
| GET | `/inventory` | `inventory.view` |
| POST | `/inventory` | `inventory.create` |
| GET | `/inventory/categories` | `inventory.view` |
| POST | `/inventory/categories` | `inventory.categories.manage` |
| PUT | `/inventory/categories/{id}` | `inventory.categories.manage` |
| DELETE | `/inventory/categories/{id}` | `inventory.categories.manage` |
| GET | `/inventory/{id}` | `inventory.view` |
| PUT | `/inventory/{id}` | `inventory.update` |
| DELETE | `/inventory/{id}` | `inventory.delete` |
| POST | `/inventory/{id}/adjustments` | `inventory.adjust` |
| GET | `/inventory/{id}/transactions` | `inventory.view` |
| GET, POST | `/customers` | `customers.view`, `customers.create` |
| GET, PUT, DELETE | `/customers/{id}` | `customers.view`, `customers.update`, `customers.delete` |
| GET | `/customers/{id}/account`, `/customers/{id}/history` | `customers.view` plus related billing/order view permissions |
| GET, POST | `/suppliers` | `suppliers.view`, `suppliers.create` |
| GET, PUT, DELETE | `/suppliers/{id}` | `suppliers.view`, `suppliers.update`, `suppliers.delete` |
| GET | `/suppliers/{id}/account`, `/suppliers/{id}/history` | `suppliers.view` plus `purchases.view` for financial data |
| GET | `/audit-logs` | `audit_logs.view` (administrator only by default) |
| GET, POST | `/employees` | `employees.view`, `employees.create` |
| GET, PUT, DELETE | `/employees/{id}` | `employees.view`, `employees.update`, `employees.delete` |
| GET, POST | `/attendance` | `attendance.view`, `attendance.manage` |
| GET, POST | `/leaves` | `leaves.view`, `leaves.apply` |
| PUT | `/leaves/{id}` | `leaves.apply` |
| POST | `/leaves/{id}/approve`, `/leaves/{id}/reject` | `leaves.approve` |
| GET, POST | `/production/jobs` | `production.view`, `production.create` |
| GET, PUT, DELETE | `/production/jobs/{id}` | `production.view`, `production.update`, `production.delete` |
| POST | `/production/jobs/{id}/materials`, `/materials/{line}/consumption` | `production.materials.manage` |
| POST | `/production/jobs/{id}/status`, `/complete` | `production.update`, `production.materials.manage` |
| PUT | `/production/jobs/{id}/stages/{stage}` | `production.stages.manage` |
| GET, POST | `/bills` | `bills.view`, `bills.create` |
| GET, PUT, DELETE | `/bills/{id}` | `bills.view`, `bills.update` (DELETE voids an unpaid bill) |
| POST | `/bills/{id}/payments` | `bills.pay` |
| GET, POST | `/sales-orders` | `sales_orders.view`, `sales_orders.create` |
| GET, PUT, DELETE | `/sales-orders/{id}` | `sales_orders.view`, `sales_orders.update` (DELETE archives a draft) |
| POST | `/sales-orders/{id}/confirm`, `/cancel` | `sales_orders.confirm`, `sales_orders.cancel` |
| POST | `/sales-orders/{id}/invoice` | `sales_orders.invoice` and `bills.create` |
| GET, POST | `/purchases` | `purchases.view`, `purchases.create` (immediate receipt also requires `purchases.receive`) |
| GET, PUT, DELETE | `/purchases/{id}` | `purchases.view`, `purchases.update` (DELETE cancels an order or voids an unpaid receipt) |
| POST | `/purchases/{id}/order` | `purchases.update` |
| POST | `/purchases/{id}/receive` | `purchases.receive` |
| POST | `/purchases/{id}/payments` | `purchases.pay` |
| GET | `/finance/summary` | `finance.view` |
| GET | `/finance/transactions` | `finance.view` plus source permissions (`bills.view`, `purchases.view`, `expenses.view`) |
| GET, POST | `/expenses` | `expenses.view`, `expenses.manage` |
| GET, PUT, DELETE | `/expenses/{id}` | `expenses.view`, `expenses.manage` |
| GET | `/notifications` | `notifications.view` |
| POST | `/notifications` | `notifications.manage` |
| POST | `/notifications/{id}/read`, `/notifications/read-all` | `notifications.view` |
| DELETE | `/notifications/{id}`, `/notifications/read` | `notifications.view` |

The dashboard returns database-derived inventory and production metrics, plus workforce, pending leave, finance, unread notification, and permission-scoped recent transactions. The recent feed combines stock movements, invoices, received purchases, receipts, supplier payments, and expenses available to the signed-in user's module permissions. Inventory list parameters include `q`, `category_id`, `low_stock`, `sort_by`, `sort_order`, `page`, and `per_page` (maximum 100). Customer and supplier list endpoints support `q`, `sort_by`, `sort_order`, `page`, and `per_page` (maximum 100); customers also support `customer_type`. Inventory creation accepts opening quantity and net weight; later stock changes must use the adjustment endpoint so the ledger remains intact. Purchase, sales-order, and invoice lines reject net weight greater than a supplied gross weight; omitted gross weight remains unknown (`null`). Bill totals and payment balances are computed by the backend. Finance transaction history supports `q`, `direction` (`income` or `outflow`), `from`, `to`, `page`, and `per_page`; it combines customer receipts, supplier payments, and expenses, and only includes each source when the user has its view permission. Laravel validation errors return HTTP 422 with field errors; unauthenticated requests return 401 and missing permissions return 403.

See [API details](docs/API.md) for payload shapes. Android 10 and later save invoice PDFs and report CSV/PDF files under Downloads/Raj Silver Industries. Older Android versions save them in the app-specific Documents folder.

## Tests and checks

Flutter widget checks:

```powershell
flutter test
```

Laravel feature tests use an in-memory SQLite database when the `pdo_sqlite` extension is installed:

```powershell
Set-Location backend
composer test
```

The API test suite covers authentication, password reset/change and token revocation, audit log redaction/access, model factory relationships, user/role administration and access-manager safeguards, business settings permissions and per-user preference isolation, inventory ledger entries and dashboard summaries, every report type with inclusive date boundaries and financial reconciliation, month-end finance summary bounds for bills, purchases, receipts, supplier payments, and expenses, report module permissions, customer/supplier account balances and transaction history, employee salary read/write permissions (including clearing salary and changing pay frequency), attendance uniqueness, leave overlap checks, leave review transitions, production material/output ledger consistency, sales order invoicing and stock consistency, sales/purchase payment consistency, expense permissions/summary totals, permission-scoped finance transaction history with filtering and pagination, and notification ownership/read/dismiss behavior. Run migrations and tests only against a disposable development/test database. Do not point test or migration commands at a production database.

## Production deployment

1. Deploy `backend/` to a PHP 8.3+ host using Composer's production install (`composer install --no-dev --optimize-autoloader`).
2. Set a unique `APP_KEY`, `APP_ENV=production`, `APP_DEBUG=false`, production database credentials, a real mail transport, and explicit allowed web origins in server-managed environment variables. Do not commit `.env`.
3. Create a least-privilege MySQL account, enable TLS for external database links, and configure automated encrypted backups and restore checks.
4. Run `php artisan migrate --force` as a reviewed deployment step. Do not use `migrate:fresh` on production.
5. Serve only Laravel's `public/` directory through a TLS-enabled web server. Configure queue workers and scheduled tasks when those workflows are added.
6. Confirm the permanent Android and iOS application identifiers, then build signed Flutter releases with the production HTTPS API URL supplied as `--dart-define=API_BASE_URL=...`.
7. Rotate demo credentials and tokens, configure monitoring/log retention, and restrict access to the database and application logs.

### Android release signing

Android debug builds use the local debug key. Release APK/AAB tasks require a dedicated keystore and will fail if signing is not configured; the debug key is never used for releases. Keep the keystore outside the repository and provide these values through protected environment variables or the build system's secret store:

- `ANDROID_KEYSTORE_PATH`: absolute path to the private `.jks` or `.keystore` file
- `ANDROID_KEYSTORE_PASSWORD`: keystore password
- `ANDROID_KEY_ALIAS`: signing key alias
- `ANDROID_KEY_PASSWORD`: signing key password

After setting them in the build environment, create a signed Android App Bundle with:

```powershell
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

Do not put real passwords or the keystore in source control. The Android and iOS app identifier is `com.rajsilverindustries.business`, with iOS tests under `com.rajsilverindustries.business.RunnerTests`. Confirm this identifier is available to the business's app-store accounts before the first publishing submission; changing it after release creates a different app identity.

The Android build currently uses Flutter 3.44.4 with AGP 9.0.1. Its `android.newDsl=false` and `android.builtInKotlin=false` settings retain Flutter's compatibility path while Flutter and Android plugins migrate. Keep those flags until the Flutter SDK and every Android plugin support the new DSL and built-in Kotlin; Flutter documents built-in Kotlin support for app projects from Flutter 3.47 onward in its [migration guide](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin).

## Environment note

For current verified and pending acceptance checks, see [Acceptance status](docs/ACCEPTANCE_STATUS.md).

The local development environment has PHP 8.3, Composer, and MySQL available through Laragon. The `raj_silver_development` database is migrated and seeded; all 18 migrations are recorded as run. The nullable gross-weight and purchase-order status migrations applied without rewriting existing receipts. The current Laravel suite passed 61 tests (567 assertions) against in-memory SQLite. An earlier MySQL acceptance run passed against a newly created isolated database (`raj_silver_mysql_acceptance_20261128`); the development database was not used for that test run. The API health check returned HTTP 200 with the database ready, and the documented demo account signed in successfully. Flutter `dart analyze` reports no issues. The full Flutter suite passed 41 tests, with the opt-in live API test skipped by default; the eight safe-area viewport tests passed. The opt-in Dio-to-Laravel health integration test passed against the running API after the latest dashboard changes. PDF tests generate Hindi invoice content and multipage reports without Helvetica Unicode warnings; licensed Roboto fonts and the Devanagari fallback render rupee and Indic text. A fresh Android debug APK built successfully and was installed on the emulator; dashboard metrics, recent transactions, and inventory records loaded from the API. The recent-transactions feed showed the seeded silver bar opening movement (19,500.000 g), and the inventory form's Save button remained above the system navigation bar when scrolled to the bottom. Android release assembly was verified to stop before release compilation when dedicated signing values are absent. The timeout message was reproduced when Laravel was stopped; after it was started, the host health check and authenticated preference saves from `emulator-5554` succeeded. During development, keep Laravel running on port 8000 with `backend/start-dev-server.ps1`. On this Windows setup, `run-android-emulator.ps1` restores ADB reverse and launches Flutter with the forwarded API URL when direct `10.0.2.2` access is unavailable.
