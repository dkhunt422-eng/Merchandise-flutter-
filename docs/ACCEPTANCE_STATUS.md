# Acceptance status

Updated: 2026-11-29

This document records evidence gathered while completing the existing Raj Silver Industries application. A historical pass does not imply that a check was repeated after a later source change.

## Verified

| Area | Evidence |
| --- | --- |
| Laravel and MySQL | The local `/api/v1/health` endpoint returned HTTP 200 with `status=ok` and `database=ok`. All 18 migrations are recorded as `Ran` in `raj_silver_development`. |
| Backend tests | Re-ran PHPUnit on 2026-11-29: 61 tests and 567 assertions passed using the configured in-memory SQLite test database. The earlier MySQL acceptance run used a separate isolated database; it did not use the development database. |
| Authentication | The documented development account received a Sanctum token and the protected `/api/me` and logout workflows were verified. |
| REST API surface and authorization | `php artisan route:list --path=api/v1` reports 107 versioned routes across the requested business modules. Protected routes are grouped under Sanctum and use action policies or permission middleware; login and password-reset routes are rate limited. |
| Emulator API route and timeout recovery | Rechecked on 2026-11-29: `emulator-5554` is authorized. The app saved application preferences through its configured `http://10.0.2.2:8000/api/v1` API, and the host health route returned HTTP 200 with `status=ok` and `database=ok`. The earlier timeout was reproduced when no server was listening on port 8000; keep Laravel running with `backend/start-dev-server.ps1` while using the app. |
| Business modules | Active feature modules, API routes, permission checks, and feature tests exist for inventory, production, workforce and leave, sales, purchases, parties, finance, notifications, settings, access management, reports, and audit history. |
| Active frontend stub scan | Searches of routed feature/core code found no TODO/FIXME/coming-soon markers, mock/sample API data, constant-null callbacks, or unimplemented-error markers. The legacy `lib/Screens/` prototypes remain unrouted. |
| Money handling | Flutter financial values remain decimal strings, and payment-entry positivity validation uses string digits instead of binary floating point. A direct Dart smoke check passed six valid/invalid cases. Laravel billing and purchasing services use `Brick\Math\BigDecimal` for authoritative totals. |
| Silver-rate requirement | The dashboard and its widget test contain no live silver-rate widget or market-rate fetch. |
| Flutter static checks | Re-ran `dart analyze` on 2026-11-29; it reported no issues for the full project. |
| Flutter tests | Re-ran the complete regular Flutter suite on 2026-11-29: 41 passed and one opt-in live API test was skipped by default. This includes the dashboard recent-transaction and empty-state widget checks. The eight inventory, transaction, party, workforce, production, and purchasing safe-area tests passed. |
| Flutter API integration | Re-ran the opt-in Dio-to-Laravel health integration test against `http://127.0.0.1:8000/api/v1` after the dashboard change; it passed. |
| Theme preferences | On `emulator-5554`, switched to Light and saved, then restored System default and saved. The emulator follows its dark system appearance after restoration. |
| Flutter screen organization | `main.dart` now contains app bootstrap, provider registration, and themes; navigation, settings, and help have dedicated files. Analysis is clean, the full Flutter suite passed after the extraction, and Android debug compilation succeeded. |
| PDF glyph and currency rendering | PDF tests passed with Hindi invoice content and a multipage report, without the earlier Helvetica Unicode warnings. Licensed Roboto fonts are embedded with the Devanagari fallback, and report/invoice financial values use `₹`. |
| Android build and launch | A fresh debug APK built successfully on 2026-11-29, installed on `emulator-5554`, and launched into the dashboard without Flutter errors. Dashboard metrics and the recent-transactions feed displayed API-backed records, including the seeded silver bar opening movement at 19,500.000 g; the inventory screen also displayed API-backed records. |
| Status-bar contrast | Verified on the emulator in dark system mode: the light business shell now shows dark status-bar icons for legibility. |
| On-device safe-area layout | On `emulator-5554`, the inventory form scrolled to its Save button, which remained visible above Android's system navigation bar. Other form viewport cases are covered by the passing widget tests. |

## Still needs verification

| Area | Current status |
| --- | --- |
| iOS build | Not run because this development workspace is on Windows. |

The emulator uses `run-android-emulator.ps1` to recreate ADB reverse and launch Flutter with the forwarded API URL when direct `10.0.2.2` access is unavailable. Laravel must be running first. Flutter verification was run through the SDK's Dart entry point because the SDK cache lockfile is not accessible to the normal sandboxed launcher; the requested test suite, API integration test, analysis, Android debug build, and emulator launch all completed successfully.
