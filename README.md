# Frappe Mobile Item App

Production-ready Flutter mobile client for Frappe / ERPNext with:

- role-aware navigation
- POS checkout
- Sales Invoice and Sale Order workflows
- stock and stock-taking tools
- report screens and exports
- Bluetooth / USB / PDF printing
- English / Myanmar localization
- device-local draft persistence and theme customization

## Overview

This app is designed for mobile operations around ERPNext-backed retail and inventory workflows. It combines transactional screens such as POS and Sales Invoice with operational tools such as Stock Balance, Stock Taking, Expenses, printer setup, and custom reports.

The app is optimized for:

- cashier workflows
- inventory review and counting
- invoice creation and payment collection
- thermal receipt printing
- role-filtered access to modules and reports

## Key Capabilities

- Secure server URL setup and login
- Role-based drawer and bottom navigation
- POS item catalog with local cart persistence
- Sales Invoice CRUD, checkout, payment, and print actions
- Sale Order POS-style create flow plus CRUD list/detail pages
- Purchase Invoice, Expenses, and master CRUD modules
- Stock Balance browsing and `BCN Stock Taking` CRUD
- Shared report framework with export actions
- Theme Studio with device-local theme preferences
- English / Myanmar UI localization

## Feature Matrix

| Area | What it covers |
| --- | --- |
| Auth | Server setup, login, session restore, logout |
| Navigation | Permission-aware drawer, shell tabs, route guards |
| POS | Item catalog, add to cart, checkout draft, payment, return mode |
| Sales | Sales Invoice CRUD, POS invoice creation, Sale Order flows |
| Purchasing | Purchase Invoice CRUD and payment support |
| Inventory | Items, Item Groups, Brands, Batches, Warehouses, Stock Balances, Stock Taking |
| Accounting | Expenses, Mode of Payment, payment-related utilities |
| Reports | Shared report pages, BCN reports, export to Excel / PDF |
| Printing | Bluetooth, USB, system print, server print format selection |
| Customization | Theme Studio, runtime language switching |

## Repository Structure

- `lib/app` : app bootstrap, router, shell, navigation policy, theme
- `lib/core` : networking, storage, feedback, printing, permissions, shared widgets
- `lib/features/auth` : login, server setup, session restore
- `lib/features/items` : item CRUD and item browsing UI
- `lib/features/pos` : POS catalog, cart, checkout, payment flow
- `lib/features/sales_invoices` : Sales Invoice CRUD and print orchestration
- `lib/features/sales_orders` : Sale Order POS-style create flow and CRUD
- `lib/features/stock_balances` : Stock Balance list, detail, and supporting lookups
- `lib/features/stock_taking` : `BCN Stock Taking` CRUD and count-entry workflow
- `lib/features/reports` : shared report framework and custom report pages
- `lib/features/printer_setup` : printer setup and print configuration UI
- `docs` : operational docs, release docs, and workflow notes
- `test` : unit and widget tests

## Prerequisites

Before running the app locally, make sure you have:

- Flutter with Dart SDK compatible with `sdk: ^3.10.8`
- Android Studio or a working Android SDK
- at least one Android emulator or physical Android device
- access to a reachable Frappe / ERPNext server over `https://`

Optional but recommended:

- Bluetooth printer hardware for thermal print testing
- USB OTG-capable Android device for USB printer testing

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

## Configuration Notes

### Server

- The user configures the ERPNext server URL inside the app.
- The app expects a secure `https://` URL.
- Changing the server URL clears local app data tied to the previous server.

### Localization

- Runtime UI localization supports `Eng` and `MM`.
- Localization source is managed through Flutter `gen-l10n`.
- After changing ARB files, run:

```bash
flutter gen-l10n
```

### Crowdin Translation Management

This repo uses a management-only Crowdin flow.

- `lib/l10n/app_en.arb` remains the source of truth for English keys and source strings.
- Crowdin manages translation values, especially `lib/l10n/app_my.arb`.
- The app runtime still uses Flutter `gen-l10n`; it does not fetch translations from Crowdin at runtime.
- Translation sync is scaffolded through:
  - [crowdin.yml](crowdin.yml)
  - [.github/workflows/crowdin-sync.yml](.github/workflows/crowdin-sync.yml)

Required GitHub repository secrets:

- `CROWDIN_PROJECT_ID`
- `CROWDIN_PERSONAL_TOKEN`

Recommended workflow:

1. Developer updates `lib/l10n/app_en.arb`.
2. GitHub Action uploads the source file to Crowdin.
3. Translators update Myanmar strings in Crowdin.
4. GitHub Action downloads translated ARB files and refreshes generated localization files with `flutter gen-l10n`.
5. The workflow opens a pull request with the updated localization files.

Notes:

- Keep repo-side ARB filenames stable as `app_en.arb` and `app_my.arb`.
- Crowdin should manage translation values, not rename app locale filenames.
- Because this is a build-time localization flow, translation changes appear in the app after the synced PR is merged and the app is rebuilt or hot restarted.

### Local Persistence

- POS cart data is stored locally on the device.
- checkout draft data is stored locally for resume / retry flows
- theme preferences are stored locally
- secure storage recovery is built in for corrupted encrypted values

### Printing

- Printing is available through Bluetooth, USB, PDF / system print, and server format flows.
- Some printer actions require device permissions or hardware support.

## Core Workflows

### Auth and Navigation

1. User configures a server URL.
2. User signs in.
3. Session restore redirects to the first allowed route.
4. Drawer and shell tabs are filtered by permission policy.

See: [docs/navigation-and-permissions.md](docs/navigation-and-permissions.md)

### POS

1. POS loads items with POS profile context.
2. Add-to-cart writes draft lines to local Drift storage.
3. Checkout saves customer / warehouse / date / payment draft state locally.
4. Confirm payment runs invoice create and submit flow.
5. Success can continue into print actions.

See: [lib/features/pos/README.md](lib/features/pos/README.md)

### Printing

1. POS or Sales Invoice success flow calls the print coordinator.
2. User chooses the print path.
3. Printer setup and format selection are resolved.
4. Bluetooth, USB, PDF, or system print flow executes.

See:

- [docs/printing.md](docs/printing.md)
- [lib/features/sales_invoices/README.md](lib/features/sales_invoices/README.md)

### Reports

Reports share:

- common filter patterns
- table rendering
- retry and empty states
- export actions

See: [lib/features/reports/README.md](lib/features/reports/README.md)

### Stock Taking

`BCN Stock Taking` supports:

- CRUD list / detail / create / edit flows
- warehouse-aware item lookup
- scan or typed item search
- stock balance lookup from `Bin`
- counted quantity entry through `Ground Qty`

See: [docs/stock-taking.md](docs/stock-taking.md)

### Theme Studio

Theme Studio writes device-local theme tokens and applies them across the app.

See: [lib/app/theme/README.md](lib/app/theme/README.md)

## Documentation Map

### Setup and Operations

- [docs/navigation-and-permissions.md](docs/navigation-and-permissions.md)
- [docs/printing.md](docs/printing.md)
- [docs/stock-taking.md](docs/stock-taking.md)
- [docs/github-actions-apk-build.md](docs/github-actions-apk-build.md)

### Release and QA

- [docs/release-checklist.md](docs/release-checklist.md)
- [docs/qa-smoke-template.md](docs/qa-smoke-template.md)
- [docs/printer-manual-smoke.md](docs/printer-manual-smoke.md)
- [CHANGELOG.md](CHANGELOG.md)

### Team Notes

- [docs/team-conventions.md](docs/team-conventions.md)

## CI

GitHub Actions currently runs the standard Flutter verification flow:

- `flutter pub get`
- `dart run build_runner build --delete-conflicting-outputs`
- `dart analyze`
- `flutter test`

Workflow files:

- [.github/workflows/flutter_ci.yml](.github/workflows/flutter_ci.yml)
- [.github/workflows/flutter_apk_build.yml](.github/workflows/flutter_apk_build.yml)

## Troubleshooting

### Emulator install fails with insufficient storage

If `flutter run` fails with:

`INSTALL_FAILED_INSUFFICIENT_STORAGE`

then the APK built correctly, but the target emulator or device ran out of storage.

Recommended fix:

1. wipe emulator data
2. remove unused apps from the emulator
3. increase emulator storage if needed
4. rerun `flutter run`

### pub advisory warnings

If you see warnings like:

`Failed to decode advisories ... advisoriesUpdated must be a String`

that is typically a pub.dev advisory format issue against the current SDK tooling. If dependencies still resolve and the app builds, it is usually not the runtime blocker.

### Localization warnings

After ARB changes, always run:

```bash
flutter gen-l10n
```

because this repo uses `l10n.yaml`, and generated localization files must stay in sync with the ARB keys.

### Printer not found or print unavailable

Check:

- selected print interface
- printer permissions
- Bluetooth / USB device availability
- configured print format path

Then follow the manual checks in [docs/printer-manual-smoke.md](docs/printer-manual-smoke.md).

## Release Checklist

Before cutting a build:

1. run analyze and tests
2. run localization generation if ARB changed
3. complete manual smoke checks
4. verify printer flows that match the target release
5. update `CHANGELOG.md`

## Contributing Notes

When making feature or localization changes:

1. keep work inside the correct feature folder
2. prefer shared app components over one-off UI patterns
3. run `flutter gen-l10n` after ARB changes
4. run focused `dart analyze` or `flutter analyze`
5. run focused tests for changed workflow paths where applicable

## Notes

- This app is optimized around ERPNext-backed operational workflows rather than offline-only standalone use.
- Some server behavior depends on ERPNext doctype field names and permissions.
- Print behavior depends on both app configuration and hardware availability.
