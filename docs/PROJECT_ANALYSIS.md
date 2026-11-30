# Raj Silver Industries: repository analysis

> This document records the repository's original preimplementation baseline. Current implementation and remaining work are summarized in the progress section below and in [API coverage](API.md).

## Repository architecture

- The repository root is a Flutter application targeting Android, iOS, web, desktop, and Windows.
- The active entry point is `lib/main.dart`. It contains the app theme, navigation shell, screen implementations, shared in-memory data, and common UI helpers in one library.
- `lib/Screens/` contains a parallel set of screen implementations and model classes. These files are not imported by `main.dart`, so they are not part of the running application.
- `test/widget_test.dart` is the generated Flutter counter test. There is no backend, API client, database schema, or migration history.
- `pubspec.yaml` currently depends only on Flutter and Cupertino Icons. No image or font assets are registered.

## Existing functionality

The active app includes login, dashboard, inventory, production, workforce, leave, billing, suppliers, customers, finance, reports, settings, notifications, and menu views. The bottom navigation reaches the dashboard, inventory, production, workforce, and menu. Several local forms can add rows, and leave requests can change status during the current process lifetime. The dashboard does not show live silver rates.

The alternate screen set includes more detailed visual treatments for login, inventory, production, customers, suppliers, workforce, leave, notifications, and orders/billing. It also defines local model classes. Since it is disconnected from the entry point, it currently serves only as unused source, not as working app functionality.

## Gaps and risks

- Login in the active app accepts any values and opens the app without authentication. A separate unused login screen has prefilled phone/PIN values and unimplemented actions.
- Business data is static sample data or process-local lists. Changes do not persist and dashboard totals are not backed by records.
- Inventory, production, billing, workforce, leave, finance, and reporting have no server integration. Some actions are no-ops; some forms do not validate their full input.
- There is no server-side identity, role or permission enforcement, audit trail, transaction handling, or financial/stock ledger.
- The settings implementation is embedded in `main.dart`; the parallel `lib/Screens/settings_screen.dart` file is empty.
- The current widget test checks a counter that the application does not contain.
- `README.md` still describes a new Flutter starter project.
- At analysis time, Dart 3.12.2 was available. PHP, Composer, and MySQL were not on PATH. Flutter analysis/build/test could not yet be confirmed because the Flutter tool could not access its SDK cache lockfile under the current sandbox permissions.

## Recommended implementation sequence

1. Preserve the current visual system and record this baseline before changing app flows.
2. Add a Laravel API project with Sanctum authentication, a normalized MySQL schema, seeded roles/permissions, request validation, resources, and transactional service methods.
3. Establish shared Flutter API configuration, Dio client, secure token storage, auth state, and consistent loading/error handling.
4. Connect feature slices to real APIs, starting with authentication and inventory/stock history, then production, workforce/leave, customers/suppliers, purchases, billing/payments, finance, notifications, settings, and reports.
5. Enforce permissions in Laravel and mirror them in Flutter navigation and actions. Keep financial and stock calculations authoritative on the server and use decimal columns for quantities, weights, rates, and money.
6. Replace the starter test with app-focused widget tests and add Laravel feature tests. Run migrations only against a fresh development database, then run API and Flutter checks.
7. Finish setup, emulator/device networking, API, seeder, and deployment documentation.

This sequence keeps each increment reviewable and avoids presenting local demo data as production records.

## Implementation progress

The active Flutter application now uses a Laravel REST API for authentication and the implemented business modules. MySQL migrations, Sanctum authentication, request validation, API resources, resource policies, role permissions, transaction services, and feature tests are present under `backend/`. Connected workflows are organized under `lib/features/`; `lib/main.dart` configures dependencies, authentication, and themes, the permission-aware navigation shell is in `lib/core/app_shell.dart`, and settings/help are in their feature folders. Unreachable embedded prototype screens and their process-local sample data were removed from the active entry point. The parallel `lib/Screens/` files remain inactive and are not routed by the app.

Connected workflows now include inventory movements and adjustment, production jobs and material use/output, attendance and leave review, customer/supplier CRUD and account history, sales orders and invoices with payments, purchase orders with draft/order/receive/cancel transitions and supplier payments, finance/expenses, per-user notifications, settings/preferences, user/role management, and date-filtered reports. Purchase-order inventory and supplier balances update only when the order is received. Android saves invoice PDF and report CSV/PDF exports to Downloads; iOS generates PDFs and shares PDFs/CSVs through the system share sheet. The dashboard does not include live silver rates. Session restoration retains the saved token during temporary API failures and offers a retry; it clears tokens rejected with 401.

The local `raj_silver_development` MySQL database is migrated and seeded. The API starts with PHP 8.3 and Composer dependencies installed; `/api/v1/health` returned HTTP 200 with database status `ok`, and the documented demo account successfully received a Sanctum token. The nullable gross-weight and purchase-order status migrations applied to this MySQL database without rewriting existing purchase receipts. The current Laravel feature suite passed 61 tests (567 assertions) on in-memory SQLite. An earlier 60-test/552-assertion MySQL acceptance run used a newly created isolated database, `raj_silver_mysql_acceptance_20261128`; the development database was not used for that test run. Flutter `dart analyze` reported no issues; the full Flutter suite passed 41 tests, with the opt-in live test skipped by default. The eight form viewport tests passed, and the opt-in Dio-to-Laravel health integration test passed against the running API. A fresh Android debug APK built on 2026-11-29 and was installed on `emulator-5554`; the app launched into the dashboard and fetched dashboard/inventory records from the API. The permission-scoped recent-transactions feed showed the seeded silver bar opening stock movement at 19,500.000 g. The inventory form scrolled to its Save button above the system navigation bar. The Android/iOS app identifier is `com.rajsilverindustries.business`, with the iOS display name set to Raj Silver Industries; the business should confirm the identifier is available in its store accounts before first publication. iOS export uses the system share sheet, and a CocoaPods setup is present; an iOS build has not been run because this workspace is on Windows. Android release signing uses protected environment variables and release assembly fails before compilation if a dedicated keystore is missing; this was verified with a release build attempt. The current AGP 9/Flutter 3.44 build uses Flutter's migration compatibility flags because Android plugins still use the legacy Kotlin plugin; remove them only after the SDK and all plugins complete the documented migration. Kotlin incremental compilation is disabled to avoid the Windows cross-drive cache failure from compiling plugins stored on `C:` while the project is on `F:`. A timeout reproduction found no server listening on port 8000; after starting Laravel, the host health endpoint and authenticated preference saves from `emulator-5554` at `10.0.2.2:8000` succeeded. ADB reverse remains available as a fallback; no firewall change was needed. Leave submission/review, positive reorder-level crossing, and production assignment/status/stage changes generate in-app notifications. The parallel `lib/Screens/` prototype files remain unused by the active app.
