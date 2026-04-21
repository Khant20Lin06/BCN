# Frappe Mobile Item App

Flutter mobile client for Frappe/ERPNext with role-aware navigation, POS checkout, printing, reports, local draft persistence, and theme customization.

## What This Repo Contains

- `lib/app`: app bootstrap, router, navigation policy, theme system
- `lib/core`: shared networking, storage, feedback, printing, permissions, utilities
- `lib/features/auth`: setup, login, session restore
- `lib/features/pos`: POS catalog, local cart persistence, checkout flow
- `lib/features/sales_invoices`: invoice CRUD, print orchestration
- `lib/features/reports`: shared report framework and report pages
- `test`: unit and widget tests
- `docs`: release, navigation, and printing docs

## Local Setup

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart analyze
flutter test
flutter run
```

Optional Sentry bootstrap:

```bash
flutter run --dart-define=SENTRY_DSN=your_dsn_here
```

## CI

GitHub Actions runs:

- `flutter pub get`
- `dart run build_runner build --delete-conflicting-outputs`
- `dart analyze`
- `flutter test`

Workflow file:
- [.github/workflows/flutter_ci.yml](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.github/workflows/flutter_ci.yml)
- [.github/workflows/flutter_apk_build.yml](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.github/workflows/flutter_apk_build.yml)

APK build setup guide:
- [docs/github-actions-apk-build.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/github-actions-apk-build.md)

## Core Workflows

### Auth and Navigation

1. User configures a secure `https://` server URL.
2. User signs in.
3. Router restores session and redirects to the first allowed home.
4. Drawer and shell tabs are filtered by role/navigation policy.

See:
- [docs/navigation-and-permissions.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/navigation-and-permissions.md)

### POS

1. POS catalog loads items with POS profile context.
2. Add-to-cart writes draft lines to local Drift storage.
3. Checkout saves customer/warehouse/date/payment draft state locally.
4. Confirm payment runs `create -> submit`.
5. Success clears local cart. Submit failure keeps retryable draft state.

See:
- [lib/features/pos/README.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/pos/README.md)

### Printing

1. Sales Invoice and POS success flows call the print coordinator.
2. User chooses print action.
3. Server print format is selected when needed.
4. PDF/system print, Bluetooth, or USB flow runs based on the selected path.

See:
- [docs/printing.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/printing.md)
- [lib/features/sales_invoices/README.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/README.md)

### Reports

Reports share a common filter panel, table renderer, empty state, and retry pattern.

See:
- [lib/features/reports/README.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/README.md)

### Theme Studio

Theme Studio writes device-local theme tokens and applies them across the app.

See:
- [lib/app/theme/README.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/app/theme/README.md)

## Release Process

Before cutting a build, use:

- [docs/release-checklist.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/release-checklist.md)
- [docs/qa-smoke-template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/qa-smoke-template.md)
- [docs/printer-manual-smoke.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/printer-manual-smoke.md)
- [CHANGELOG.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/CHANGELOG.md)
- [docs/team-conventions.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/team-conventions.md)

## Notes

- Changing the server URL clears cached app data that is tied to the previous server.
- POS cart and checkout draft state are stored locally on the device.
- Secure storage recovery is built in for corrupted encrypted values.
