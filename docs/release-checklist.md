# Release Checklist

Use this checklist before generating a QA build or production build.

## 1. Versioning

- Update app version in [pubspec.yaml](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/pubspec.yaml)
- Add release notes entry to [CHANGELOG.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/CHANGELOG.md)

## 2. Code Health

- Run `flutter pub get`
- Run `dart run build_runner build --delete-conflicting-outputs`
- Run `dart analyze`
- Run `flutter test`

## 3. Auth and Navigation Smoke Test

- Server setup works with valid `https://` URL
- Login works
- Logout works
- Cashier lands on POS
- Admin lands on the expected first allowed home
- Drawer items match role
- Bottom nav matches role

## 4. POS Smoke Test

- POS catalog loads
- search works
- barcode scan path works
- add to cart persists
- cart survives screen reopen
- checkout info saves
- payment method saves
- confirm payment creates and submits invoice
- submit-failed retry path still works

## 5. Printing Smoke Test

- Sales Invoice print option sheet opens
- server print format picker opens
- system PDF print works
- share PDF works
- Bluetooth choose printer opens
- Bluetooth receipt format picker opens
- USB choose printer opens
- USB receipt print path works
- real-device Bluetooth and USB smoke run is recorded in [docs/qa-smoke-template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/qa-smoke-template.md)
- printer rehearsal follows [docs/printer-manual-smoke.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/printer-manual-smoke.md)

## 6. Reports Smoke Test

- Available Batch Report loads
- BCN Sales Summary by Item loads
- BCN Stock Balance with Prices loads
- BCN Sales Total by Customer with Invoice loads
- retry states render correctly
- no table overflow on small screens

## 7. Theme Smoke Test

- Theme Studio opens
- color picker works
- reset works
- app theme persists after app restart

## 8. Device Storage / Secure Storage

- app launches clean on fresh install
- app handles old/corrupted secure storage safely
- server URL change clears stale cached server-specific state

## 9. Build Outputs

- debug APK builds
- release APK/AAB builds
- GitHub Actions APK workflow runs successfully if the team uses CI releases
- signing secrets are configured if a signed release APK is required
- generated files are committed if required by the team workflow

## 10. Release Notes

- summarize user-facing changes
- list risky areas touched
- note any migration or setup changes
- note any printer behavior changes

## 11. Release Rehearsal

- one release candidate build is installed on a real Android phone
- one cashier account smoke run is completed end to end
- one admin account smoke run is completed end to end
- Bluetooth printer manual smoke is completed
- USB printer manual smoke is completed
- QA evidence is recorded in [docs/qa-smoke-template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/qa-smoke-template.md)
- blockers are triaged before sign-off

## Sign-off

- Engineering checked
- QA checked
- Release notes ready
- Real-device rehearsal checked
