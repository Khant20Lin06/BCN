# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Flutter mobile client for Frappe / ERPNext (`frappe_mobile_item_app`, package name `com.erpcore.frappe_mobile_item_app`). Targets Android primarily. Dart SDK `^3.10.8`. State management: Riverpod. Routing: `go_router`. Local persistence: Drift + `flutter_secure_storage`. HTTP: Dio. Code generation: `build_runner` (Drift, Freezed, json_serializable). Localization: Flutter `gen-l10n` from ARB files; Crowdin manages translations out-of-band.

## Common Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # required after Drift / Freezed / json_serializable changes
flutter gen-l10n                                           # required after any ARB change
dart analyze
flutter test
flutter test test/path/to/file_test.dart                   # single test file
flutter run                                                # picks the connected device/emulator
flutter run --dart-define=SENTRY_DSN=your_dsn_here         # optional Sentry bootstrap (see lib/app/bootstrap.dart)
```

CI runs the same four steps: `pub get`, `build_runner`, `dart analyze`, `flutter test` (`.github/workflows/flutter_ci.yml`).

**CHANGELOG enforcement:** CI requires `CHANGELOG.md` updates for any change that touches runtime behavior (POS, printing, reports, navigation, auth, local DB, secure storage, build). Skip only for docs / comments / test-only refactors.

## Architecture

Feature-based layout under `lib/features/<feature>/{data,domain,presentation}`. App bootstrap and global concerns live in `lib/app`. Cross-feature utilities live in `lib/core`. Entry point is `lib/main.dart` → `lib/app/bootstrap.dart` (initializes secure storage + optional Sentry, then wraps `FrappeMobileApp` in a `ProviderScope`).

### Cross-Cutting Patterns (do not bypass)

**Routing & permissions are centralized.** Do not spread route authorization across pages.
- Routes: `lib/app/router/app_router.dart`
- Drawer/tab visibility: `lib/app/navigation/role_navigation_policy.dart`
- Route permission checks: `lib/core/permissions/app_permission_resolver.dart`
- Post-login landing: `RoleNavigationPolicy.firstAllowedHome(session)` (POS → cashier fallbacks → first readable module → `/profile`)
- See `docs/navigation-and-permissions.md`

**Printing is coordinated in one place.** Do not add a parallel print flow for POS vs Sales Invoice — both route through the same coordinator.
- Coordinator: `lib/features/sales_invoices/presentation/controllers/print_action_coordinator.dart`
- Print paths: Bluetooth thermal, USB, server PDF, system print/share
- Prefer server print formats over hardcoded app-side templates
- See `docs/printing.md`

**Reports share a generic page + per-report filter seeds.** Do not create new bespoke report pages unless the report has truly unique UI needs.
- Generic page: `lib/features/reports/presentation/pages/frappe_report_page.dart` (used by ~5 reports)
- Custom pages exist only for `available_batch_report_page.dart` and `bcn_payment_ledger_report_page.dart`
- Report definitions: `lib/features/reports/domain/definitions/*.dart`, registered in `app_report_catalog.dart`
- Adding a new report variant with different filters: add an `AppReportDataMode` enum value, add a `_build…FilterSeed` method in `frappe_report_remote_ds.dart`, and wire it in the `fetchFilterSeed` / `fetchReport` switches. Filter UI is rendered by `report_filter_panel.dart` from `FrappeReportFilterSeed` flags.
- Shared widgets: `ReportTableView`, `ReportFilterPanel`, `ReportEmptyState`. The table's `footer:` parameter renders inside the scrollable column area. Frappe API often returns a "total" row at the end of `rows` (sometimes with null text columns) — handle accordingly in the page, not in the shared table widget.

**Localization is build-time.** Runtime does not fetch translations.
- Source of truth: `lib/l10n/app_en.arb` (English keys + source strings)
- Myanmar: `lib/l10n/app_my.arb` (managed by Crowdin)
- After editing any ARB key you must run `flutter gen-l10n` — the generated `app_localizations*.dart` files must stay in sync or builds break
- Config: `l10n.yaml`
- Plural / parameterized keys use Flutter ICU placeholders with explicit type declarations (see existing entries like `nValuesSelectedLabel`)

**Theme is token-driven and persisted device-local.**
- Tokens: `lib/app/theme/theme_customization.dart`
- Apply theme: `lib/app/theme/app_theme.dart`
- Add new visual knobs as tokens before referencing colors directly in widgets

### Data Flow Conventions

- Network: Dio via `lib/core/network/dio_factory.dart` and `frappe_api_client.dart`. Errors flow through `lib/core/error/app_exception.dart` and `frappe_error_message.dart`; surface them via shared feedback (`lib/core/feedback/`), not per-page snackbars.
- Local DB: Drift (`lib/core/storage/local_database.dart` + `local_database.g.dart`). Always re-run `build_runner` after schema changes.
- Secure storage: wrapped in `lib/core/storage/secure_storage_service.dart` with recovery for corrupted encrypted values — use the wrapper, not `FlutterSecureStorage` directly.
- Realtime: `lib/core/realtime/frappe_realtime_service.dart` (socket.io). Reports use `DoctypeLiveRefreshBinding` to auto-refresh on relevant doctype changes.
- Form widgets: prefer shared input components in `lib/core/widgets/app_form_components.dart` and `hover_clear_suffix.dart` for consistent hover-clear (`X`) behavior. Note: `AppHoverClearTextField`'s built-in clear button is suppressed when `readOnly: true` — for tap-to-pick fields, supply an explicit suffix icon.

## Conventions

- **Server URL** is configured at runtime per user; changing it clears local app data tied to the previous server.
- **Frappe field assumptions**: mobile payload mapping assumes specific doctype field names (especially Stock Taking — see `docs/stock-taking.md`). If a server install renames fields, update the mapping rather than working around it on the page.
- **PR template** (`.github/pull_request_template.md`) requires concrete verification commands and smoke-test descriptions — avoid vague "tested locally" notes per `docs/team-conventions.md`.

## Feature READMEs

Several features have their own README with maintenance rules — read them before touching that area:
- `lib/features/pos/README.md` — POS catalog, cart, checkout draft, submit retry
- `lib/features/sales_invoices/README.md` — invoice CRUD + print orchestration
- `lib/features/reports/README.md` — report framework
- `lib/app/theme/README.md` — theme tokens

## Troubleshooting Notes (from README)

- `INSTALL_FAILED_INSUFFICIENT_STORAGE`: emulator out of space, not a build problem
- pub advisory format warnings can be ignored if `pub get` still resolves
- Localization key not found → ran ARB edit but forgot `flutter gen-l10n`
