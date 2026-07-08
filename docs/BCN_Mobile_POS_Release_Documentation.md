# BCN Eazy POS — Mobile Application
## Release 0.4.1 Beta / UAT Documentation

**Technical Documentation | Functional Documentation | UAT Checklist**

Prepared for BCN Release 0.4.1 — Updated 2026-06-01

---

| Document | Version | Scope | Status |
|---|---|---|---|
| BCN Eazy POS Mobile | Beta 0.4.1 | POS, Invoices, Inventory, Reports, Printing | Ready for UAT Review |

---

## 1. Executive Summary

This document consolidates the technical, functional, and UAT documentation for **BCN Eazy POS Mobile Application Release 0.4.1 Beta**. The application is a production-grade Flutter mobile client connecting to a Frappe / ERPNext backend.

- Release 0.4.1 covers Point of Sale (POS), Purchase Order Processing (POP), Sales & Purchase Invoice management, Inventory (Stock Balances, Stock Taking), Customer & Supplier management, Item master, 7 custom Reports, Thermal/PDF Printing, and Role-based Access Control.
- The app targets Android primarily and integrates with Frappe Cloud via REST API.
- No Desk access is required for operational users (cashiers, stock staff).
- Bluetooth thermal printing, barcode scanning, and real-time data refresh are supported in this release.
- Camera QR scanning for POS items is supported via mobile barcode scanner integration.
- Branding uses BCN green, theme token system, and release label in the app.

---

## 2. Release 0.4.1 Scope

| Area | Included in Release 0.4.1 | Deferred / Future |
|---|---|---|
| POS | Catalog, cart, checkout, payment, returns, draft persistence, stock warnings | — |
| POP | Purchase cart, checkout, supplier selection, draft persistence | — |
| Sales Invoices | Full CRUD, submit, cancel, amend, payment entry, print | Bulk operations |
| Purchase Invoices | Full CRUD, submit, payment entry | Bulk operations |
| Sales Orders | Create, browse catalog, cart workflow | Advanced order tracking |
| Customers | Full CRUD, email, phone, price list | CRM integration |
| Suppliers | Full CRUD, groups, payment terms | Advanced procurement |
| Items | Full CRUD, UOM, batch, barcode, pricing | Advanced item variants |
| Item Groups / Brands / Batches | Full CRUD | Batch expiry automation |
| Stock Balances | Read-only view, warehouse/item filter | Write-back adjustments |
| Stock Taking | Create, record ground qty, submit | Variance auto-post |
| Reports (7 types) | Filter, run, table view, retry | PDF export, advanced analytics |
| Thermal Printing | Bluetooth, USB, ESC/POS, server PDF | Wireless LAN printing |
| Theme Studio | Token-based color customization | Theme marketplace |
| Role-based Access | Admin, Cashier, Stock User, Sales User | Advanced permission editor |

---

## 3. Functional Documentation

### 3.1 User Roles

| Role | Purpose | Accessible Modules |
|---|---|---|
| BCN Eazy POS Admin | Full system access, all modules | All 25 modules |
| BCN Eazy POS Cashier | Daily POS and cashier operations | POS, Customers (CR), Sales Invoices (CR), Stock Balances (R), Stock Taking (R), Expense Entries (CRUD), Territories (R) |
| Stock Manager User | Inventory management | Items, Item Groups, Brands, Batches, Warehouses, Stock Balances, Stock Taking |
| Sales User | Sales-focused operations | Customers, Sales Invoices, Territories, Item Prices (Manager), Reports |
| Purchase User | Procurement operations | Suppliers, Purchase Invoices, Items (R) |
| System Manager | Full system access same as Admin | All modules |

---

### 3.2 Navigation Structure

**Bottom Shell Tabs** (Dynamic — shown based on role):

| Tab | Route | Shown For |
|---|---|---|
| Sales | `/pos` | Cashier, Admin (canOpenPos) |
| Items | `/items` | Admin, Stock User |
| Customers | `/customers` | Admin, Sales User, Cashier |
| Territory | `/territories` | Admin, Sales User, Cashier |
| Stock | `/stock-balances` | Admin, Stock User, Cashier |
| Expenses | `/expense-entries` | Admin, Cashier |

**Drawer Menu Items** (25+ items, role-filtered):

- POS, Sales Orders
- Items, Item Groups, Brands, Batches
- Warehouses, Territories
- Profile, Suppliers
- Purchase Invoices, Mode of Payments, POS Profiles
- Customers, Sales Invoices
- Item Prices, Stock Balance, Stock Taking (Ground Stock)
- Expense Types, Expense Entries
- Printer Setup, Receipt Form, Theme Studio
- Reports (and 7 specialized report pages)

---

### 3.3 POS (Point of Sale) Flow

1. Cashier logs in and lands on POS catalog page.
2. Cashier sets User Information (warehouse, customer, date) before first checkout.
3. System loads items filtered by selected warehouse and price list.
4. Cashier searches items by code, name, or barcode scan.
5. Cashier adds items to cart; system validates stock availability.
6. Cart shows stock warnings for items with insufficient quantity.
7. Cashier taps Check Out; system validates payment requirements.
8. Payment sheet opens automatically when user info is complete.
9. Customer email and phone are displayed in payment sheet when available.
10. Cashier confirms payment and submits; system creates Sales Invoice.
11. On success, print dialog opens for thermal or PDF receipt.
12. For returns, cashier enters Return Mode and creates negative invoice.
13. Draft persists locally if submission fails; retry is available.

---

### 3.4 POP (Purchase Order Processing) Flow

1. User opens POP module and browses supplier item catalog.
2. User selects supplier and adds items to purchase cart.
3. User sets warehouse, date, currency, mode of payment.
4. User taps checkout to create and submit Purchase Invoice.
5. Draft persists locally if submission fails; retry is available.

---

### 3.5 Sales Invoice Flow

1. User opens Sales Invoice List and creates a new invoice or views an existing one.
2. User selects customer, currency, and posting date.
3. User adds line items with quantity, rate, UOM, batch/serial number.
4. System validates stock and batch availability.
5. User saves as draft or submits directly.
6. On submit, stock is updated in ERPNext.
7. User can create payment entry from invoice detail page.
8. User can print receipt (thermal or PDF) from invoice detail.
9. Submitted invoices can be cancelled (with linked document checks).
10. Cancelled invoices can be amended for corrections.
11. Return invoices (negative) are supported.

---

### 3.6 Stock Taking Flow

1. User opens Stock Taking (Ground Stock) module.
2. User creates a new stock count entry.
3. User selects warehouse and item by code or barcode scan.
4. System loads current stock balance for reference.
5. User selects UOM and Ground UOM; enters ground quantity.
6. User enters transaction date/time (timezone: Asia/Bangkok).
7. User saves the entry (Draft status).
8. User or manager submits the entry to finalize.
9. Submitted entries can be cancelled if needed.
10. List shows ID, Status chip (colored: Draft=orange, Submitted=green, Cancelled=red), Transaction Date.

---

### 3.7 Report Flow

1. User opens a specific report from Reports page or drawer.
2. System loads filter options from server (companies, warehouses, item groups, etc.).
3. User sets date range, filters (multi-select supported for warehouse, item group, item code, customer group, customer).
4. User taps Run Report; system fetches data from Frappe report API.
5. Results display in a scrollable table with column headers.
6. User can search/filter table rows locally.
7. Real-time refresh triggers when relevant doctypes change (via socket.io).
8. User can export results (server PDF formats where available).

---

### 3.8 Printing Flow

1. User initiates print from Sales Invoice Detail, POS success dialog, or Standalone Receipt page.
2. Print Coordinator checks configured printer setup (Bluetooth or USB).
3. For Standard format: ESC/POS bytes are built from receipt mapper; sent to thermal printer.
4. For server formats: PDF bytes are fetched from Frappe; printed via system print dialog or shared.
5. Printer Setup page allows configuring and discovering Bluetooth/USB printers.
6. Receipt Footer text is pulled from `BCN Retail Mobile Settings.print_footer` on the server.

---

## 4. Technical Documentation

### 4.1 Architecture

- **Platform:** Android (primary), iOS supported
- **Framework:** Flutter 3.x, Dart SDK ^3.10.8
- **State Management:** flutter_riverpod ^2.6.1
- **Navigation:** go_router ^16.3.0 with permission-based route guards
- **HTTP Client:** Dio ^5.9.0 via `FrappeApiClient` wrapper
- **Local Database:** Drift 2.x (SQLite) for cart persistence and item caching
- **Secure Storage:** flutter_secure_storage ^9.2.4 (with encrypted value recovery)
- **Realtime:** socket.io via `FrappeRealtimeService` for live doctype refresh
- **Printing:** ESC/POS (thermal_printer), PDF (printing package), server PDF
- **Localization:** Flutter gen-l10n from ARB files (English + Myanmar)
- **Error Tracking:** Sentry Flutter ^9.7.0 (optional, DSN via `--dart-define`)
- **Logging:** Talker Flutter ^4.9.3 with structured trace domains (AUTH, POS, PRINT, REPORT)

---

### 4.2 Core Dependencies

| Package | Version | Purpose |
|---|---|---|
| flutter_riverpod | ^2.6.1 | State management |
| go_router | ^16.3.0 | Declarative routing |
| dio | ^5.9.0 | HTTP networking |
| drift | ^2.29.0 | Local SQLite database |
| flutter_secure_storage | ^9.2.4 | Encrypted token storage |
| intl | ^0.20.2 | Date/number formatting |
| google_fonts | ^6.3.2 | Custom typography |
| sentry_flutter | ^9.7.0 | Crash reporting |
| talker_flutter | ^4.9.3 | Structured logging |
| freezed_annotation | ^3.1.0 | Immutable data classes |
| json_annotation | ^4.11.0 | JSON serialization |

---

### 4.3 Main Feature Modules

| Module | Route | Key DocTypes | CRUD Level |
|---|---|---|---|
| POS | `/pos`, `/pos/cart` | Sales Invoice, Item, Customer | Create + Submit |
| POP | `/pop`, `/pop/cart` | Purchase Invoice, Item, Supplier | Create + Submit |
| Sales Invoices | `/sales-invoices` | Sales Invoice, Payment Entry | Full + Submit/Cancel/Amend |
| Purchase Invoices | `/purchase-invoices` | Purchase Invoice, Payment Entry | Full + Submit |
| Sales Orders | `/sale-orders` | Sales Order | Create + Submit |
| Items | `/items` | Item, Item Price | Full CRUD |
| Item Groups | `/item-groups` | Item Group | Full CRUD |
| Brands | `/brands` | Brand | Full CRUD |
| Batches | `/batches` | Batch | Full CRUD |
| Customers | `/customers` | Customer | Full CRUD |
| Suppliers | `/suppliers` | Supplier | Full CRUD |
| Warehouses | `/warehouses` | Warehouse | Full CRUD |
| Territories | `/territories` | Territory | Full CRUD |
| Item Prices | `/item-prices` | Item Price | Read + Manager CRUD |
| Mode of Payments | `/mode-of-payments` | Mode of Payment | Read + Manager CRUD |
| Stock Balances | `/stock-balances` | Bin | Read Only |
| Stock Taking | `/stock-taking` | BCN Stock Taking | Create + Submit/Cancel |
| Expense Types | `/expense-types` | BCN Expense Type | Read Only |
| Expense Entries | `/expense-entries` | BCN Expense Entry | Full CRUD + Submit |
| Reports | `/reports` + 7 sub-routes | BCN custom scripts | Run + Filter |
| Printer Setup | `/printer-setup` | BCN Retail Mobile Settings | Read + Configure |
| Standalone Receipt | `/standalone-receipt` | — | Print Only |
| Theme Studio | `/theme-studio` | — | Local Config |
| POS Profiles | — | POS Profile | Read Only |
| Auth / Profile | `/auth-gate`, `/profile` | User, Session | Read + Own-Edit |

---

### 4.4 Data Flow Architecture

```
User Action
    │
    ▼
Presentation Layer (ConsumerStatefulWidget + Riverpod)
    │
    ▼
Controller / StateNotifier
    │
    ├──► Remote: FrappeApiClient (Dio) → Frappe REST API
    │         └── frappe.client.get / get_list / insert / set_value
    │
    └──► Local:  Drift SQLite (cart, item cache, session)
                  SecureStorageService (auth token, settings)
```

---

### 4.5 Custom DocTypes Used

| DocType | Module | Purpose |
|---|---|---|
| BCN Stock Taking | Stock Taking | Ground stock count records |
| BCN Expense Entry | Expenses | Employee expense records |
| BCN Expense Type | Expenses | Expense category master |
| BCN Retail Mobile Settings | Printing | App-wide print footer and settings |
| BCN Point Transaction | Reports | Point ledger (report data source) |

---

### 4.6 Localization

- **Languages:** English (en), Myanmar (my)
- **Source files:** `lib/l10n/app_en.arb` (English master), `lib/l10n/app_my.arb` (Myanmar — Crowdin managed)
- **Generated files:** `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_my.dart`
- **Config:** `l10n.yaml`
- **After ARB edit:** Must run `flutter gen-l10n` to regenerate
- **Plural/parameterized keys:** Use Flutter ICU placeholders with explicit type declarations

---

### 4.7 Business Rules

| Rule | Description |
|---|---|
| Role-based routing | `RoleNavigationPolicy.firstAllowedHome()` determines post-login landing page |
| POS access | Cashier role OR canRead(salesInvoices) OR canRead(items) grants POS tab |
| Cart isolation | Cart entries are scoped to `username` key in local SQLite database |
| Stock validation | POS checkout validates stock before payment sheet opens |
| Draft persistence | POS and POP cart drafts survive app restart; retry is available on failure |
| Thermal print footer | Footer text loaded from `BCN Retail Mobile Settings.print_footer` on server |
| Submitted-only ledger | Point Ledger and recent points use submitted transactions only |
| Hover-clear suffix | All text fields show clear (×) button on desktop hover; always visible on mobile |
| Report timeout | Report run requests use 90-second receive timeout (extended for slow server scripts) |
| Real-time refresh | Reports bind to doctype change events via socket.io for auto-refresh |
| Secure storage recovery | Encrypted value corruption is auto-recovered on app start |
| Server URL change | Changing server URL clears all local data tied to previous server |

---

### 4.8 Known Technical Notes

- POS catalog uses cached-first loading; background refresh updates visible items.
- Barcode scanning is supported in Item List, Sales Invoice Form, and Purchase Invoice Form with permission guidance.
- Report filter seeds are loaded in parallel using `Future.wait` to minimize latency.
- `BCN Sales Summary V2` uses a paired field/value filter matching ERPNext website behavior.
- `available_batch_report_page.dart` and `bcn_payment_ledger_report_page.dart` have custom UI; all other reports use the shared `frappe_report_page.dart`.
- Printer Setup → Footer text saves to Frappe via `/api/method/frappe.client.set_single_value`.
- If page updates do not appear after deployment, clear browser cache and Frappe website cache.
- Static report caches (`_metadataCache`, `_reportCache`) persist in memory until app restart; they are not cleared on logout in Release 0.4.1.

---

## 5. UAT Documentation

### 5.1 UAT Entry Criteria

- [ ] User can login to BCN Eazy POS with valid Frappe credentials.
- [ ] Required master data exists: Item, POS Profile, Warehouse, Customer, Supplier, Mode of Payment, Point Activity.
- [ ] At least one test Sales Invoice with line items is available.
- [ ] At least one active Bluetooth or USB thermal printer is configured (for printing tests).
- [ ] ERPNext server is reachable from the test device.
- [ ] Test device has camera permission granted (for barcode scanning tests).
- [ ] At least one BCN Stock Taking record exists or can be created.

---

### 5.2 UAT Test Cases

#### Module: Authentication & Navigation

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-01 | Login as Admin | Open app, enter valid credentials, tap Login | Dashboard opens; all drawer items visible | Pending |
| UAT-02 | Login as Cashier | Login with cashier account | POS tab shown; Items/Suppliers/Reports tabs hidden | Pending |
| UAT-03 | Logout | Open drawer, tap Logout | Session cleared; login page shown | Pending |
| UAT-04 | Wrong credentials | Enter wrong password | Error message shown; no crash | Pending |
| UAT-05 | Language switch | Settings → Language → Myanmar | App text switches to Myanmar language | Pending |

#### Module: POS

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-06 | Open POS | Tap POS tab | Catalog loads with items | Pending |
| UAT-07 | Set user info | Tap POS tab footer (Sales), set warehouse + customer | Info saved; catalog refreshes for warehouse | Pending |
| UAT-08 | Search item by name | Type item name in search | Matching items displayed | Pending |
| UAT-09 | Scan barcode | Tap scan icon, scan item barcode | Item found and added to cart | Pending |
| UAT-10 | Add to cart | Tap item → set qty → Add To Cart | Item appears in cart with correct qty and total | Pending |
| UAT-11 | Stock warning | Add item with qty exceeding stock | Warning chip shown on cart entry | Pending |
| UAT-12 | Checkout | Cart → Check Out → Confirm Payment | Sales Invoice created and submitted | Pending |
| UAT-13 | Print receipt | After checkout → Yes to print | Thermal or PDF receipt prints/previews | Pending |
| UAT-14 | Return mode | POS → Return Mode → scan/add item → submit | Negative Sales Invoice created | Pending |
| UAT-15 | Draft recovery | Force-close app mid-checkout, reopen | Cart and draft restored; retry available | Pending |
| UAT-16 | Customer email/phone in payment | Select customer with email/phone, open payment sheet | Email and phone shown in payment sheet | Pending |

#### Module: Sales Invoices

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-17 | View invoice list | Open Sales Invoices | List loads with search and filters | Pending |
| UAT-18 | Create invoice | New → fill customer + items → Save | Draft invoice saved | Pending |
| UAT-19 | Submit invoice | Open draft → Submit | Invoice submitted; stock updated | Pending |
| UAT-20 | Record payment | Submitted invoice → Payment action | Payment entry created; balance updated | Pending |
| UAT-21 | Cancel invoice | Submitted invoice → Cancel | Invoice cancelled; stock reversed | Pending |
| UAT-22 | Print invoice | Invoice detail → Print | PDF or thermal receipt generated | Pending |
| UAT-23 | Return invoice | Invoice detail → Create Return | Negative invoice created | Pending |

#### Module: Stock Taking (Ground Stock)

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-24 | Create stock taking | Open Stock Taking → New | Form opens with warehouse/item fields | Pending |
| UAT-25 | Select item by code | Enter item code or scan | Item details and current stock loaded | Pending |
| UAT-26 | Enter ground qty | Fill UOM, ground UOM, ground qty | Form accepts values | Pending |
| UAT-27 | Save as draft | Tap Save | Status = Draft; entry appears in list | Pending |
| UAT-28 | Submit entry | Open draft → Submit | Status = Submitted; colored badge turns green | Pending |
| UAT-29 | Status badge colors | Check list after creating Draft, Submitted, Cancelled | Draft=orange, Submitted=green, Cancelled=red chips | Pending |

#### Module: Reports

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-30 | Open reports page | Tap Reports in drawer | 7 report cards displayed | Pending |
| UAT-31 | BCN Sales Summary by Item | Set date range + company, Run | Table with item-wise sales data displayed | Pending |
| UAT-32 | Multi-select filter | Item Group filter → Select All → Apply | All groups selected; report filters correctly | Pending |
| UAT-33 | Clear filter | Multi-select sheet → Clear | Selection cleared; report re-runs without filter | Pending |
| UAT-34 | Available Batch Report | Set item + include expired checkbox, Run | Batch rows with expiry dates displayed | Pending |
| UAT-35 | BCN Stock Balance with Prices | Set warehouse + "Show Items with Stock Balance Only", Run | Only non-zero stock rows shown | Pending |
| UAT-36 | Real-time refresh | Submit a new invoice while report is open | Report auto-refreshes | Pending |
| UAT-37 | Report timeout | Run report on large dataset | Result appears within 90 seconds; no timeout error | Pending |

#### Module: Printing

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-38 | Configure BT printer | Printer Setup → scan → select printer | Printer saved and shown as configured | Pending |
| UAT-39 | Print thermal receipt | POS checkout → print → Bluetooth | Receipt prints on thermal printer | Pending |
| UAT-40 | Print PDF | Invoice detail → Print → server format | PDF preview opens / sent to system print | Pending |
| UAT-41 | Footer text | Set footer in Printer Setup, print receipt | Footer text appears on receipt bottom | Pending |

#### Module: Customers & Suppliers

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-42 | Create customer | Customers → New → fill name/phone/email → Save | Customer created; visible in list | Pending |
| UAT-43 | Edit customer | Open customer → Edit → update phone → Save | Phone updated | Pending |
| UAT-44 | Customer in POS | New customer created during POS checkout | Customer selectable in POS user info | Pending |
| UAT-45 | Create supplier | Suppliers → New → fill details → Save | Supplier created | Pending |

#### Module: Mobile Responsiveness & UX

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-46 | Portrait orientation | Use app in portrait mode on phone | All pages readable and usable | Pending |
| UAT-47 | Landscape orientation | Rotate to landscape | Layout adapts; no overflow | Pending |
| UAT-48 | Hover clear button | On desktop/tablet, hover over text field with value | Clear (×) icon appears; tap clears field | Pending |
| UAT-49 | Myanmar language | Switch to Myanmar, navigate all pages | Myanmar text displays correctly | Pending |
| UAT-50 | Theme customization | Theme Studio → change button color | App theme updates immediately | Pending |

---

### 5.3 UAT Exit Criteria

- [ ] All critical UAT cases (UAT-01 to UAT-29) pass without blocker.
- [ ] POS checkout flow completes end-to-end (catalog → cart → submit → print).
- [ ] Stock Taking create, submit, and colored status badges work correctly.
- [ ] Reports load with correct filter behavior including Select All / Clear All.
- [ ] At least one thermal print completes successfully.
- [ ] Myanmar localization displays correctly on all key pages.
- [ ] No unhandled crash or freeze during any UAT test case.
- [ ] Release 0.4.1 scope is frozen; new feature requests go to Release 0.5 backlog.
- [ ] Business owner and technical lead sign off UAT.

---

## 6. Release 0.5 Backlog

- Static report cache clearing on logout (security improvement).
- `Asia/Bangkok` timezone — derive from server session instead of hardcode.
- CSV/PDF export for reports (client-side).
- Advanced card artwork templates.
- Card block/lost workflow.
- Advanced dashboard analytics and role-based widgets.
- Batch expiry auto-notification.
- Server-side QR image generation.
- Offline mode with full sync queue.
- Push notification for submitted invoices and stock alerts.

---

## 7. Common Commands

```bash
# Get dependencies
flutter pub get

# Code generation (after Drift / Freezed / json_serializable changes)
dart run build_runner build --delete-conflicting-outputs

# Regenerate localization (after any ARB file change)
flutter gen-l10n

# Static analysis
dart analyze

# Run all tests
flutter test

# Run single test file
flutter test test/path/to/file_test.dart

# Run app on connected device
flutter run

# Run with Sentry DSN
flutter run --dart-define=SENTRY_DSN=your_dsn_here
```

---

## 8. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `INSTALL_FAILED_INSUFFICIENT_STORAGE` | Emulator disk full | Clear emulator storage or use physical device |
| Localization key missing | ARB edited but `flutter gen-l10n` not run | Run `flutter gen-l10n` |
| Build errors after model change | build_runner output stale | Run `dart run build_runner build --delete-conflicting-outputs` |
| Report not loading / timeout | Slow server script | Wait up to 90s; retry if needed |
| Clear button not showing | Widget rendered without localization context | Ensure `MaterialApp` has `localizationsDelegates` |
| POS catalog not refreshing | Old cached data | Pull to refresh or restart app |
| Printer not found | Bluetooth off or permissions denied | Enable Bluetooth; grant location + Bluetooth permissions |
| App language not switching | ARB file missing key | Add key to both `app_en.arb` and `app_my.arb`, run `flutter gen-l10n` |

---

## 9. Sign-Off

| Role | Name | Signature | Date |
|---|---|---|---|
| Business Owner | | | |
| Project Lead | | | |
| Functional Consultant | | | |
| Technical Lead | | | |
| QA Lead | | | |
