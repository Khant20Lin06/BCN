# Frappe Mobile Item App

Flutter mobile client for Frappe/ERPNext with role-aware navigation, secure server setup, login, and CRUD-style operational modules.

## Current App Flow

1. Open the app and complete the server setup step with a valid `https://` Frappe base URL.
2. Sign in with username, email, or phone plus password.
3. The router sends the user to the first module allowed by the stored session permissions.
4. The drawer exposes only the modules the current user can access.

## Included Modules

- Items
- Profile
- Customers
- Sales Invoices
- Item Prices
- Stock Balances
- Theme customization

## Tech Stack

- Flutter 3.38.9
- Dart 3.10.8
- Riverpod
- go_router
- Dio
- Drift
- flutter_secure_storage
- Sentry (optional via `--dart-define`)

## Project Structure

- `lib/app`: bootstrap, router, theme
- `lib/core`: network, storage, feedback, logging, shared utilities
- `lib/features/auth`: server setup, login, forgot password, session flow
- `lib/features/*`: module-specific domain, data, and presentation layers
- `test`: widget and unit coverage
- `integration_test`: integration test entry points
- `.specs/frappe_mobile_item_app.md`: archived implementation notes from the source zip

## Local Setup

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Optional Sentry bootstrap:

```bash
flutter run --dart-define=SENTRY_DSN=your_dsn_here
```

## Notes

- The initial extraction skipped archive-only folders such as `.git` and `.idea`; Flutter tooling recreates `.dart_tool`, `.flutter-plugins-dependencies`, and `build` locally during setup.
- The server setup screen accepts only secure `https://` URLs.
- Changing the server URL is handled from the login screen.

## Verification

Verified locally on March 9, 2026:

- `flutter pub get`
- `flutter analyze`
- `flutter test`
