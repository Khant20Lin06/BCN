# Changelog

All notable changes to this project should be recorded here.

## Policy

- Update `## Unreleased` in every PR that changes app behavior, runtime flows, local storage, printing, navigation, permissions, or release artifacts.
- Docs-only or comment-only changes can skip the changelog.
- Keep entries short and user-facing when possible.
- Group entries under `Added`, `Changed`, `Fixed`, `Docs`, or `Internal`.

## Unreleased

### Added

- CI pipeline now runs `dart pub audit` for dependency security scanning and collects test coverage via `--coverage` with Codecov upload.
- Wi-Fi (TCP/IP) printer support added across the full print stack: `WifiPrinterConfig`, `WifiPrinterDevice`, `WifiReceiptService` (ESC-POS over TCP socket, port 9100 default), `WifiPrinterPickerSheet` (manual IP/port entry + live connection test), and two new print-option sheet entries (Print Wi-Fi Receipt, Choose Wi-Fi Printer). `PrintActionCoordinator` now coordinates Wi-Fi print paths alongside Bluetooth and USB. `PrinterSetupPage` shows Wi-Fi as a third interface option with IP/port saved per session. `PrinterInterface.wifi` added to storage and routing.
- Network logging interceptor now redacts `Authorization`, `Cookie`, `Set-Cookie`, and `X-API-Key` headers, plus sensitive query parameters (`pwd`, `password`, `token`, `api_key`, `api_secret`), before writing to Talker.
- In-memory log history capped at 50 entries in release builds (was unlimited); console logging disabled in release to prevent data leakage via logcat/device logs.
- Route permission lookup replaced with a data-driven static map (`_routePrefixToModule`) — 293-line if/else chain reduced to ~40 lines; adding a new CRUD route is now a one-line map entry.
- `PosPage` UI state (layout, visibleCount, loadingMore, catalogRefreshPending, prompt guards, returnCartOpened) extracted into `PosPageUiController` / `PosPageUiState` — page has no `setState` for these fields and all 8 state vars are now independently testable.
- `PurchaseInvoiceFormPage` build method (2,553 lines) split into `_buildStatusBanners`, `_buildHeaderFields`, `_buildLinesSection`, and `_buildPaymentSection` helper methods — each section is independently readable and modifiable.
- `FrappeApiClient` now caches Dio instances per `baseUrl+cookie` key; repeated API calls reuse the same configured instance instead of allocating a new one per request. Custom-timeout calls bypass the cache as before.
- POS item list (`PosItemTile`) and grid (`PosItemCard`) wrapped in `RepaintBoundary` — scroll-driven repaints are isolated to individual tiles, preventing full-list repaints on scroll.
- Sales invoices list: `loadSalesInvoices` and `loadMoreSalesInvoices` now guard against duplicate concurrent calls with `_isFetching` / `_isLoadingMoreGuard` flags, preventing redundant network requests on rapid scroll or navigation.
- Report result cache is now scoped per username so users on a shared device never see each other's cached report data.
- Report result cache is now capped at 60 entries with LRU eviction to prevent unbounded memory growth.
- Local database schema v8 adds indexes on `cached_items(item_code)`, `cached_items(item_group)`, `cached_items(disabled)`, `pos_carts(user_id)`, and `pos_catalog_cache_entries(cache_key, sort_order)` for faster search and catalog queries.
- Error interceptor now maps known Frappe/Python exception class names (IntegrityError, PermissionError, ValidationError, etc.) to safe user-facing messages, and strips server file-system paths from error strings to prevent information disclosure.
- Permission resolver role name strings extracted to named constants (`_roleAdmin`, `_roleCashier`, `_roleSysMgr`) and cashier-allowed module set extracted to `_cashierModules` constant for a single maintenance point.

### Changed

- `PosCheckoutFlowController.confirmPayment()` (256 lines) split into five focused helpers: `_validateCheckoutInputs`, `_resolveCheckoutContext`, `_validateResolvedContext`, `_revalidateAndUpdateCart`, `_validateStock`, and `_createAndSubmitInvoice` — each independently testable.
- Session storage now records a `savedAt` timestamp; sessions older than 30 days are automatically cleared on app resume to limit exposure from stolen devices.
- Login flow now overwrites the password field in the request map immediately after the HTTP call completes (in a `finally` block) to shrink the window credentials sit in memory.

- BCN Sales Summary V2 now has a paired field/value filter (pick "Item Code", "Item Group", or "Brand", then pick a specific value) matching the website pattern, replacing the standalone Item Group multi-select.
- BCN Stock Balance with Prices report now shows the full website filter set: Company, Warehouse (multi), Item Group (multi), Item Code (multi), Selling Price List, Buying Price List, and a "Show Items with Stock Balance Only" checkbox.
- BCN Sales Total by Customer with Invoice report now shows Customer Group (multi) and Customer (multi) filters in addition to Company and date range.
- Available Batch Report now shows all 8 website filters: Company, Date, Item, Warehouse, Warehouse Type, Batch No, Include Expired Batches checkbox, and Show Item Name checkbox.
- CI workflow for analyze, codegen, and tests.
- POS local persistence tests, checkout resilience tests, and print coordinator tests.
- Project docs, feature READMEs, release checklist, and PR template.

### Changed

- POS page, print module, navigation policy, theme studio, and reports were split into clearer responsibility boundaries.
- Shared retry/error feedback patterns now align across POS, printing, and reports.
- POS catalog now uses cached-first loading, earlier catalog prefetching, and cart stock warnings before checkout.
- POS catalog now respects the selected warehouse for visible stock items and uses the selected price list for displayed item rates.
- POS cart checkout now opens the payment sheet directly when user information is already complete.
- POS payment sheet now shows customer email and phone when those values are available.
- Re-tapping the POS footer tab now reopens the POS user information sheet for quick edits.
- Customer create/edit now supports email and phone number fields in addition to default price list.
- POS user information now shows a loading state while customer-linked price list, email, and phone details are being refreshed.
- POS item list now shows an inline loading state while visible items are being refreshed in the background.

### Fixed

- Search state no longer persists when navigating away from and back to a list page. All 15 list controllers (`StockBalances`, `Customers`, `Suppliers`, `SalesInvoices`, `PurchaseInvoices`, `Items`, `Batches`, `Brands`, `ItemGroups`, `ItemPrices`, `ModeOfPayments`, `Territories`, `Users`, `Warehouses`, `StockTaking`) now accept `resetSearch: true` (default) on their primary load method — page entry always shows the full unfiltered list. Pull-to-refresh and live-refresh callbacks pass `resetSearch: false` so an active search is preserved during background refreshes.
- Keyboard now dismisses when tapping outside any text field or search bar anywhere in the app. A root-level `GestureDetector` in `FrappeMobileApp.builder` calls `FocusManager.instance.primaryFocus?.unfocus()` on every tap, so no per-page handling is required.

- BCN Stock Balance with Prices "Show Items with Stock Balance Only" checkbox now correctly filters out zero-stock rows (filter key corrected from `show_stock_balance_only` to `show_all` to match the server script).
- BCN Sales Total by Customer with Invoice default From Date now matches the website (today − 1 month instead of today).
- BCN Sales Total by Customer with Invoice no longer shows a spurious "Total" label on the last invoice sub-row (the auto-inject logic is now skipped for indent-based reports).
- Available Batch Report "Show Item Name" and "Include Expired Batches" toggles now send explicit 0/1 values so toggling OFF correctly overrides any previously remembered ON state.
- Report run requests now use a 90-second receive timeout (up from 20 seconds) so slow-running server reports no longer trigger the retry chain and appear to hang indefinitely.
- Shared barcode scanning now shows retry and permission guidance for item, sales, and purchase flows, and item list scanning reports when no barcode match is found.

### Internal

- Standardized `AUTH`, `POS`, `PRINT`, and `REPORT` trace logging for easier diagnostics across runtime flows.
