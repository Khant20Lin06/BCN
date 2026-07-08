# BCN Eazy POS — Mobile Application
## Feature Requirements Specification (FRS)
## UAT Checklist & Test Cases

**Document Type:** Feature Requirements Specification
**Version:** 1.0
**App Version:** 0.4.1
**Prepared:** 2026-06-04
**Status:** Ready for Review

---

| Field | Value |
|---|---|
| Project Name | BCN Eazy POS Mobile Application |
| App Package | frappe_mobile_item_app |
| Version | 0.4.1 |
| Platform | Android (Primary), iOS (Supported) |
| Backend | Frappe / ERPNext (Frappe Cloud) |
| Status | Ready for UAT Review |

---

## 1. Executive Summary

BCN Eazy POS Mobile is a production-grade Flutter mobile application connecting to a Frappe/ERPNext backend. It serves retail cashiers, inventory managers, sales staff, and administrators with role-filtered access to **25 modules** covering Point of Sale, Invoice Management, Stock Control, Purchasing, Reporting, and Thermal Printing — all in both English and Myanmar languages.

**Key Capabilities:**
- Role-based access control with 8 role types and 12 permission actions
- Point of Sale with cached-first catalog, cart draft persistence, and print-on-checkout
- Sales & Purchase Invoice full lifecycle (Create → Submit → Cancel → Amend)
- 7 custom BCN reports with multi-select filters and Excel export
- Bluetooth / USB / PDF / Server thermal printing
- Real-time data refresh via Socket.io
- Offline draft persistence (POS and POP carts survive app restart)
- English and Myanmar localization (300+ UI strings)

---

## 2. User Roles & Permissions

### 2.1 Role Definitions

| Role | Description | Key Modules |
|---|---|---|
| BCN Eazy POS Admin | Full system access, all modules | All 25 modules |
| System Manager | Full system access (same as Admin) | All 25 modules |
| BCN Eazy POS Cashier | Daily POS operations only | POS, Customers, Sales Invoices, Territories, Stock Balances, Stock Taking, Expenses |
| Stock Manager / User | Inventory operations | Items, Item Groups, Brands, Batches, Warehouses, Stock Balances, Stock Taking |
| Sales User | Sales-side operations | Items (R), Customers, Sales Invoices, Territories, Item Prices (Mgr), Reports |
| Purchase User / Buying User | Procurement operations | Suppliers, Purchase Invoices, Items (R) |
| Accounts User | Finance view | Sales Invoices (R), Purchase Invoices (R), Reports |
| HR User | Expense management | Expense Types, Expense Entries |

### 2.2 Permission Matrix

| Module | Admin | Cashier | Stock User | Sales User | Purchase User | Accounts | HR User |
|---|---|---|---|---|---|---|---|
| POS | Full | Full | — | Read | — | — | — |
| Sales Invoices | Full | CR+Sub | — | Full | — | Read | — |
| Sale Orders | Full | CR+Sub | — | Full | — | — | — |
| Purchase Invoices | Full | — | — | — | Full | Read | — |
| Items | Full | — | Full | Read | Read | Read | — |
| Item Groups | Full | — | Full | Read | — | — | — |
| Brands | Full | — | Full | Read | — | — | — |
| Batches | Full | — | Full | Read | Read | — | — |
| Warehouses | Full | — | Full | Read | — | — | — |
| Territories | Full | Read | — | Full | — | — | — |
| Customers | Full | CR | — | Full | — | Read | — |
| Suppliers | Full | — | — | — | Full | — | — |
| Stock Balances | Read | Read | Read | Read | — | — | — |
| Stock Taking | Full | CR+Sub | Full | — | — | — | — |
| Item Prices | Full | — | — | Mgr | — | — | — |
| Mode of Payments | Full | — | — | Read | — | — | — |
| Expenses | Full | Full | — | — | — | Read | Full |
| Reports | Full | — | Read | Read | Read | Read | — |
| Printer Setup | Full | Full | Full | Full | Full | Full | Full |
| Theme Studio | Full | Full | Full | Full | Full | Full | Full |

*Full = CRUD+Submit+Cancel+Amend+Print | CR = Create+Read | Mgr = Manager only | R = Read only | Sub = Submit*

### 2.3 Permission Actions

| Action | Description |
|---|---|
| Select | View in list / search |
| Read | View detail page |
| Create | Create new record |
| Write | Edit existing record |
| Delete | Remove record (Draft/Cancelled only) |
| Submit | Finalize document (docstatus 0→1) |
| Cancel | Cancel submitted document (docstatus 1→2) |
| Amend | Create amendment from cancelled |
| Print | Generate and print receipt |
| Email | Send via email |
| Report | Run and view reports |
| Share | Share with other users |

---

## 3. Navigation Structure

### 3.1 Bottom Shell Tabs (Dynamic by Role)

| Tab Label | Route | Accessible Roles |
|---|---|---|
| Sales | `/pos` | Admin, Cashier, anyone with canOpenPos |
| Items | `/items` | Admin, Stock User, Sales User |
| Customers | `/customers` | Admin, Cashier, Sales User |
| Territory | `/territories` | Admin, Cashier, Sales User |
| Stock | `/stock-balances` | Admin, Cashier, Stock User |
| Expenses | `/expense-entries` | Admin, Cashier, HR User |

### 3.2 Drawer Menu Items (Role-Filtered)

| Section | Menu Item | Route |
|---|---|---|
| Sales | POS | `/pos` |
| Sales | Sales Orders | `/sale-orders` |
| Sales | Sales Invoices | `/sales-invoices` |
| Sales | Customers | `/customers` |
| Sales | Territories | `/territories` |
| Purchase | Purchase Invoices | `/purchase-invoices` |
| Purchase | Suppliers | `/suppliers` |
| Inventory | Items | `/items` |
| Inventory | Item Groups | `/item-groups` |
| Inventory | Brands | `/brands` |
| Inventory | Batches | `/batches` |
| Inventory | Warehouses | `/warehouses` |
| Inventory | Stock Balance | `/stock-balances` |
| Inventory | Ground Stock | `/stock-taking` |
| Finance | Item Prices | `/item-prices` |
| Finance | Mode of Payments | `/mode-of-payments` |
| Finance | Expense Types | `/expense-types` |
| Finance | Expense Entries | `/expense-entries` |
| Reports | Reports Hub | `/reports` |
| Reports | Available Batch Report | `/available-batch-report` |
| Reports | BCN Payment Ledger | `/bcn-payment-ledger` |
| Reports | Sales Analysis by Qty | `/bcn-sales-analysis-by-qty` |
| Reports | Sales Summary by Item | `/bcn-sales-summary-by-item` |
| Reports | Sales Summary V2 | `/bcn-sales-summary-v2` |
| Reports | Stock Balance with Prices | `/bcn-stock-balance-with-prices` |
| Reports | Sales Total by Customer | `/bcn-sales-total-by-customer-with-invoice` |
| Settings | Printer Setup | `/printer-setup` |
| Settings | Receipt Form | `/standalone-receipt` |
| Settings | Theme Studio | `/theme-studio` |
| Profile | Profile | `/profile` |

---

## 4. Functional Requirements

### 4.1 Authentication & Session (REQ-AUTH)

| ID | Requirement | Priority |
|---|---|---|
| REQ-AUTH-01 | User must be able to enter server URL (HTTPS enforced) and login with username/password | Must Have |
| REQ-AUTH-02 | Session token must persist in encrypted device storage across app restarts | Must Have |
| REQ-AUTH-03 | App must restore session automatically on launch without re-login | Must Have |
| REQ-AUTH-04 | User must be able to login via email link (magic link flow) | Must Have |
| REQ-AUTH-05 | Forgot password flow must open server password reset page | Should Have |
| REQ-AUTH-06 | Logout must clear all local session data and redirect to login | Must Have |
| REQ-AUTH-07 | Changing server URL must clear all local data from previous server | Must Have |
| REQ-AUTH-08 | Role and permission data must be loaded from server on login and cached locally | Must Have |
| REQ-AUTH-09 | Post-login landing page must be determined by role (Cashier→POS, Admin→Items, etc.) | Must Have |

---

### 4.2 Point of Sale — POS (REQ-POS)

#### 4.2.1 Item Catalog

| ID | Requirement | Priority |
|---|---|---|
| REQ-POS-01 | Catalog must load items filtered by selected warehouse and price list | Must Have |
| REQ-POS-02 | Catalog must use cached-first loading — show local cache immediately, refresh in background | Must Have |
| REQ-POS-03 | User must be able to search items by code, name, or barcode | Must Have |
| REQ-POS-04 | User must be able to filter items by item group | Must Have |
| REQ-POS-05 | User must be able to scan item barcode with device camera | Must Have |
| REQ-POS-06 | Catalog must support lazy pagination (prefetch when 420px from bottom) | Must Have |
| REQ-POS-07 | Catalog must show current stock quantity per selected warehouse | Must Have |
| REQ-POS-08 | Catalog must support list view and card grid toggle | Should Have |
| REQ-POS-09 | Catalog must show inline loading state while refreshing visible items | Must Have |
| REQ-POS-10 | "Items updated. Tap to refresh." notification must appear after background update | Should Have |
| REQ-POS-11 | Disabled items must be hidden from POS catalog | Must Have |

#### 4.2.2 Cart Management

| ID | Requirement | Priority |
|---|---|---|
| REQ-POS-12 | Cart must persist to local SQLite database (survive app restart) | Must Have |
| REQ-POS-13 | Cart must be scoped to username (each user has isolated cart) | Must Have |
| REQ-POS-14 | User must be able to add item to cart with UOM, qty, batch selection | Must Have |
| REQ-POS-15 | Cart must show stock warning chip when item qty exceeds available stock | Must Have |
| REQ-POS-16 | User must be able to edit qty directly in cart | Must Have |
| REQ-POS-17 | User must be able to remove items from cart | Must Have |
| REQ-POS-18 | Cart must support batch/serial/expiry fields when item requires them | Must Have |
| REQ-POS-19 | Cart must auto-fill batch from available batches in selected warehouse | Should Have |

#### 4.2.3 User Information & Checkout

| ID | Requirement | Priority |
|---|---|---|
| REQ-POS-20 | Cashier must be able to set customer, warehouse, price list, and date before checkout | Must Have |
| REQ-POS-21 | Warehouse and price list must be mandatory before checkout proceeds | Must Have |
| REQ-POS-22 | Customer email and phone must be shown in payment sheet when available | Must Have |
| REQ-POS-23 | Tapping POS footer tab again must reopen user information sheet for quick edit | Must Have |
| REQ-POS-24 | Payment sheet must open automatically when user info is complete | Must Have |
| REQ-POS-25 | Customer price list, email, phone must auto-refresh when customer is changed | Must Have |

#### 4.2.4 Checkout & Payment

| ID | Requirement | Priority |
|---|---|---|
| REQ-POS-26 | User must select payment mode from configured list before confirming | Must Have |
| REQ-POS-27 | System must create and submit Sales Invoice on payment confirmation | Must Have |
| REQ-POS-28 | On submit failure, draft must be stored with serverInvoiceId for retry | Must Have |
| REQ-POS-29 | Retry submit must be available when status = submitFailed | Must Have |
| REQ-POS-30 | On success, print dialog must appear; cashier can skip | Must Have |
| REQ-POS-31 | After successful checkout, cart must be cleared and catalog reloaded | Must Have |

#### 4.2.5 Return Mode

| ID | Requirement | Priority |
|---|---|---|
| REQ-POS-32 | Return mode must be accessible from Sales Invoice detail page | Must Have |
| REQ-POS-33 | Return cart must pre-load original invoice items with original quantities | Must Have |
| REQ-POS-34 | Return quantity must not exceed original invoice quantity | Must Have |
| REQ-POS-35 | System must create negative Sales Invoice (credit note) on return submission | Must Have |
| REQ-POS-36 | Return must be blocked if credit note is already issued for the invoice | Must Have |

---

### 4.3 Sales Invoices (REQ-SINV)

| ID | Requirement | Priority |
|---|---|---|
| REQ-SINV-01 | System must display list of all Sales Invoices with search and status filter | Must Have |
| REQ-SINV-02 | User must be able to create new Sales Invoice with customer, items, date | Must Have |
| REQ-SINV-03 | User must be able to add line items with qty, rate, UOM, batch/serial | Must Have |
| REQ-SINV-04 | User must be able to submit draft invoice (docstatus 0→1) | Must Have |
| REQ-SINV-05 | User must be able to cancel submitted invoice (docstatus 1→2) | Must Have |
| REQ-SINV-06 | User must be able to amend cancelled invoice | Must Have |
| REQ-SINV-07 | User must be able to record payment entry from invoice detail | Must Have |
| REQ-SINV-08 | User must be able to print invoice via thermal (BT/USB) or PDF | Must Have |
| REQ-SINV-09 | User must be able to create return/credit note from submitted invoice | Must Have |
| REQ-SINV-10 | Invoice list must show real-time updates via Socket.io | Should Have |
| REQ-SINV-11 | Payment status (Paid/Unpaid/Partially Paid) must be displayed on list | Must Have |

---

### 4.4 Sale Orders (REQ-SO)

| ID | Requirement | Priority |
|---|---|---|
| REQ-SO-01 | User must be able to create Sale Order via POS-style cart interface | Must Have |
| REQ-SO-02 | Sale Order list must support search by order ID and customer | Must Have |
| REQ-SO-03 | User must be able to submit and cancel Sale Orders | Must Have |
| REQ-SO-04 | Delivery date must be captured on order creation | Must Have |
| REQ-SO-05 | User must be able to print Sale Order | Should Have |

---

### 4.5 Purchase Invoices & POP (REQ-PINV)

| ID | Requirement | Priority |
|---|---|---|
| REQ-PINV-01 | User must be able to create Purchase Invoice with supplier, items, date | Must Have |
| REQ-PINV-02 | POP module must provide POS-style cart for purchase order creation | Must Have |
| REQ-PINV-03 | Purchase Invoice must support submit, cancel, amend lifecycle | Must Have |
| REQ-PINV-04 | User must be able to record payment against Purchase Invoice | Must Have |
| REQ-PINV-05 | Return/Debit Note must be supported for submitted invoices | Must Have |
| REQ-PINV-06 | POP cart draft must persist locally across app restart | Must Have |
| REQ-PINV-07 | Due date must be configurable on purchase invoice | Must Have |

---

### 4.6 Item Master (REQ-ITEM)

| ID | Requirement | Priority |
|---|---|---|
| REQ-ITEM-01 | Items list must support search by code, name, and barcode scan | Must Have |
| REQ-ITEM-02 | Items must support filtering by item group, brand, and disabled status | Must Have |
| REQ-ITEM-03 | Item detail must show: code, name, group, UOM, stock qty, batch/serial flags | Must Have |
| REQ-ITEM-04 | Permitted users must be able to create and edit items | Must Have |
| REQ-ITEM-05 | Items must support multiple UOMs with conversion factors | Must Have |
| REQ-ITEM-06 | Item cache must be maintained locally (CachedItems table) | Must Have |
| REQ-ITEM-07 | Barcode scanning for item search must include retry guidance | Must Have |

---

### 4.7 Stock Balances (REQ-STOCK)

| ID | Requirement | Priority |
|---|---|---|
| REQ-STOCK-01 | System must display current stock balance per item per warehouse | Must Have |
| REQ-STOCK-02 | Stock balance list must support item code/name search | Must Have |
| REQ-STOCK-03 | Warehouse filter must be available on stock balance list | Must Have |
| REQ-STOCK-04 | Stock Balance is read-only (no create/edit/delete) | Must Have |
| REQ-STOCK-05 | POS catalog must show real-time stock per selected warehouse | Must Have |

---

### 4.8 Stock Taking / Ground Stock (REQ-ST)

| ID | Requirement | Priority |
|---|---|---|
| REQ-ST-01 | User must be able to create a new stock count record | Must Have |
| REQ-ST-02 | User must select warehouse and item (by code, name, or barcode scan) | Must Have |
| REQ-ST-03 | System must show current system stock balance for reference | Must Have |
| REQ-ST-04 | User must enter ground (physical) quantity and ground UOM | Must Have |
| REQ-ST-05 | Transaction date and time must be captured automatically | Must Have |
| REQ-ST-06 | User must be able to submit and cancel stock count records | Must Have |
| REQ-ST-07 | List page must show ID, colored status badge, and Transaction Date columns | Must Have |
| REQ-ST-08 | Status badges must be colored: Draft=orange, Submitted=green, Cancelled=red | Must Have |
| REQ-ST-09 | Batch/serial tracking must be supported if item requires it | Must Have |

---

### 4.9 Customers & Suppliers (REQ-CUS)

| ID | Requirement | Priority |
|---|---|---|
| REQ-CUS-01 | Customer list must support search by name, code, and phone | Must Have |
| REQ-CUS-02 | Customer must capture: name, group, territory, price list, email, phone | Must Have |
| REQ-CUS-03 | Cashiers must be able to create customers during POS checkout | Must Have |
| REQ-CUS-04 | Customer's default price list must auto-fill in POS when selected | Must Have |
| REQ-CUS-05 | Supplier CRUD must be accessible to Purchase User role | Must Have |
| REQ-CUS-06 | Supplier list must support search by name and supplier group | Must Have |

---

### 4.10 Reports (REQ-RPT)

| ID | Requirement | Priority |
|---|---|---|
| REQ-RPT-01 | System must provide 7 BCN custom reports accessible from drawer | Must Have |
| REQ-RPT-02 | Filter panel must support: single-select, multi-select, date range, checkbox toggles | Must Have |
| REQ-RPT-03 | Multi-select filters must support Select All and Clear All buttons in bottom sheet | Must Have |
| REQ-RPT-04 | Report table must support horizontal scrolling for wide columns | Must Have |
| REQ-RPT-05 | Report table must support client-side row search | Must Have |
| REQ-RPT-06 | Report run must use 90-second receive timeout | Must Have |
| REQ-RPT-07 | User must be able to export report to Excel | Must Have |
| REQ-RPT-08 | Real-time refresh must trigger when relevant doctypes change | Should Have |
| REQ-RPT-09 | Empty state and error state must be handled with retry option | Must Have |
| REQ-RPT-10 | Required filters must be clearly labeled before report can run | Must Have |

#### 4.10.1 Report Filter Specifications

| Report | Required Filters | Optional Filters |
|---|---|---|
| Available Batch Report | Company | Date, Item, Warehouse (multi), Warehouse Type, Batch No, Include Expired, Show Item Name |
| BCN Payment Ledger | Company, From Date, To Date | — |
| BCN Sales Analysis by Qty | Company, From Date, To Date | Item Code (multi), Brand (multi) |
| BCN Sales Summary by Item | Company | From Date, To Date, Item Group (multi), Item Code (multi) |
| BCN Sales Summary V2 | Company, From Date, To Date | Paired Filter (Field + Value), Options |
| BCN Stock Balance with Prices | Company | Warehouse (multi), Item Group (multi), Item Code (multi), Selling PL, Buying PL, Stock Only checkbox |
| BCN Sales Total by Customer | Company, From Date, To Date | Customer Group (multi), Customer (multi) |

---

### 4.11 Printing (REQ-PRINT)

| ID | Requirement | Priority |
|---|---|---|
| REQ-PRINT-01 | System must support Bluetooth thermal printer (ESC/POS) | Must Have |
| REQ-PRINT-02 | System must support USB thermal printer via OTG | Must Have |
| REQ-PRINT-03 | System must support PDF system print dialog | Must Have |
| REQ-PRINT-04 | System must support server-side print formats from Frappe | Must Have |
| REQ-PRINT-05 | Printer Setup page must allow discovery and selection of BT/USB printers | Must Have |
| REQ-PRINT-06 | Paper size must be configurable: 58mm or 80mm | Must Have |
| REQ-PRINT-07 | Receipt footer text must be loaded from BCN Retail Mobile Settings on server | Must Have |
| REQ-PRINT-08 | Myanmar font scaling must be configurable for thermal receipts | Should Have |
| REQ-PRINT-09 | Print coordinator must support fallback chain: BT→USB→PDF→System | Must Have |
| REQ-PRINT-10 | Standalone receipt form must allow manual receipt print without invoice | Should Have |

---

### 4.12 Theme Studio (REQ-THEME)

| ID | Requirement | Priority |
|---|---|---|
| REQ-THEME-01 | User must be able to customize app colors from Theme Studio | Should Have |
| REQ-THEME-02 | Color changes must apply immediately without app restart | Should Have |
| REQ-THEME-03 | Theme must persist to local device storage | Should Have |
| REQ-THEME-04 | User must be able to reset theme to default colors | Should Have |

---

### 4.13 Localization (REQ-L10N)

| ID | Requirement | Priority |
|---|---|---|
| REQ-L10N-01 | All UI text must be available in English (en) | Must Have |
| REQ-L10N-02 | All UI text must be available in Myanmar (my) | Must Have |
| REQ-L10N-03 | Language switch must apply immediately (no restart required) | Must Have |
| REQ-L10N-04 | Myanmar NotoSans font must be used for Myanmar text rendering | Must Have |
| REQ-L10N-05 | Language preference must persist across app restarts | Must Have |

---

### 4.14 Expenses (REQ-EXP)

| ID | Requirement | Priority |
|---|---|---|
| REQ-EXP-01 | Cashiers must be able to create and submit expense entries | Must Have |
| REQ-EXP-02 | Expense entries must support multiple line items with expense type | Must Have |
| REQ-EXP-03 | Expense types master list must be accessible (read-only for cashiers) | Must Have |
| REQ-EXP-04 | Expense entries must support submit and cancel lifecycle | Must Have |

---

## 5. Technical Requirements

### 5.1 Architecture

| Layer | Technology | Notes |
|---|---|---|
| UI Framework | Flutter 3.x, Dart ^3.10.8 | Material Design 3 |
| State Management | flutter_riverpod ^2.6.1 | StateNotifier pattern |
| Navigation | go_router ^16.3.0 | Permission-based route guards |
| HTTP Client | Dio ^5.9.0 | FrappeApiClient wrapper |
| Local Database | Drift ^2.29.0 (SQLite) | 6 tables, schema v7 |
| Secure Storage | flutter_secure_storage ^9.2.4 | Android KeyStore / iOS Keychain |
| Real-time | socket_io_client ^3.1.4 | Doctype change events |
| Localization | Flutter gen-l10n | ARB files, ICU format |
| Logging | talker_flutter ^4.9.3 | AUTH/POS/PRINT/REPORT domains |
| Crash Reporting | sentry_flutter ^9.7.0 | Optional via `--dart-define` |

### 5.2 Local Database Schema

| Table | Purpose | Key Fields |
|---|---|---|
| CachedItems | Item catalog cache | id, itemCode, itemName, itemGroup, stockUom, modified |
| PosCarts | POS cart header | userId, customer, warehouse, status, serverInvoiceId |
| PosCartLines | POS cart line items | cartId, itemCode, qty, rate, uom, batchNo |
| PopCarts | POP cart header | userId, supplier, warehouse, status, serverInvoiceId |
| PopCartLines | POP cart line items | cartId, itemCode, qty, rate, uom |
| PosCatalogCacheEntries | Paginated catalog cache | cacheKey, sortOrder, itemCode, stockQty |

### 5.3 POS Checkout Status State Machine

| Status | Description | Next States |
|---|---|---|
| open | Cart in progress | returnOpen, createdNotSubmitted |
| returnOpen | Return mode active | createdNotSubmitted |
| createdNotSubmitted | Invoice created on server, submit pending | submitFailed, (cleared on success) |
| submitFailed | Submit failed, retry available | (cleared on retry success) |

### 5.4 Key Business Rules

| Rule | Description |
|---|---|
| Role-based landing | firstAllowedHome() determines post-login page per role |
| POS access | Cashier role OR canRead(items) OR canRead(salesInvoices) |
| Cart isolation | PosCarts.id = "open::{username}" — one cart per user |
| Stock validation | POS warns on qty > available; does not hard-block add-to-cart |
| Draft persistence | Cart survives app restart; submit retry if serverInvoiceId exists |
| Report timeout | 90-second receive timeout for report API calls |
| Cache freshness | PosCatalogCacheEntries keyed by warehouse + price list + filters |
| Server URL change | Clears all local caches, carts, and session data |
| HTTPS enforcement | Server URL must start with https:// |
| Myanmar font | Myanmar text uses NotoSansMyanmar font in all ESC/POS receipts |

---

## 6. UAT Entry Criteria

Before UAT begins, confirm ALL of the following:

- [ ] BCN Eazy POS APK v0.4.1 installed on test device
- [ ] ERPNext server accessible from test device (HTTPS reachable)
- [ ] Test accounts created: Admin, Cashier, Stock User (at minimum)
- [ ] Master data exists: Items (min 5), Warehouses, Customers, Suppliers, POS Profile
- [ ] POS Profile configured with warehouse, price list, default customer
- [ ] Mode of Payments configured (min: Cash)
- [ ] At least one Bluetooth or USB thermal printer available
- [ ] Barcode scanner app / camera permission granted on test device
- [ ] At least one batch-tracked item with batch records in system
- [ ] BCN Retail Mobile Settings → print_footer configured on server
- [ ] Report data exists in ERPNext (Sales Invoices, Stock records)

---

## 7. UAT Test Cases

### Group A — Authentication & Session

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-A01 | Admin login | Enter server URL, admin credentials, tap Login | Dashboard opens; all modules visible in drawer | Pending |
| UAT-A02 | Cashier login | Login with cashier account | POS tab shown; Items/Reports/Suppliers tabs hidden | Pending |
| UAT-A03 | Session restore | Login, force-close app, reopen | Auto-restored to last page without re-login | Pending |
| UAT-A04 | Wrong password | Enter wrong password | Error message shown; no crash | Pending |
| UAT-A05 | Email link login | Tap "Login with email link", enter email | Server sends link; clicking opens app and logs in | Pending |
| UAT-A06 | Logout | Open drawer → Logout | Session cleared; login page shown | Pending |
| UAT-A07 | Language — English | Profile → Language → English | All UI labels in English | Pending |
| UAT-A08 | Language — Myanmar | Profile → Language → Myanmar | All UI labels in Myanmar (Unicode correct) | Pending |
| UAT-A09 | Server URL change | Enter new server URL | Prompt: "All local data will be cleared. Continue?" | Pending |

### Group B — POS Catalog & Cart

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-B01 | Open POS | Login as cashier, tap Sales tab | POS catalog opens with item list | Pending |
| UAT-B02 | Set user info | Tap Sales footer tab | User info sheet opens; fill warehouse, customer, date | Pending |
| UAT-B03 | Search item by name | Type item name in search box | Matching items displayed from cache | Pending |
| UAT-B04 | Filter by item group | Select item group filter | Catalog filtered to selected group | Pending |
| UAT-B05 | Barcode scan | Tap scan icon, scan valid barcode | Item found and add-to-cart sheet opens | Pending |
| UAT-B06 | Invalid barcode | Scan unknown barcode | "No item found" message with retry option | Pending |
| UAT-B07 | Add item to cart | Tap item → set qty=2 → Add To Cart | Cart shows item with qty=2 and correct total | Pending |
| UAT-B08 | Stock warning | Add item with qty > available stock | Warning chip shown on cart item | Pending |
| UAT-B09 | Edit qty in cart | Tap qty in cart, change to 3 | Qty and total update immediately | Pending |
| UAT-B10 | Remove from cart | Swipe/tap remove on cart item | Item removed; total recalculated | Pending |
| UAT-B11 | Add batch item | Add item with batch tracking | Batch selection sheet appears; select batch | Pending |
| UAT-B12 | Cart persists | Add items, force-close app, reopen | Cart restored with all items intact | Pending |
| UAT-B13 | Re-tap POS tab | On POS page, tap Sales footer tab again | User info sheet reopens for quick edit | Pending |
| UAT-B14 | Customer price list | Select customer with default price list | Price list auto-fills in user info | Pending |
| UAT-B15 | Customer email/phone | Select customer with email+phone, proceed to payment | Email and phone shown in payment sheet | Pending |

### Group C — POS Checkout & Payment

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-C01 | Normal checkout | Cart with items → Check Out → Confirm Payment | Sales Invoice created and submitted | Pending |
| UAT-C02 | Payment mode select | Open payment sheet | Payment mode dropdown populated from server | Pending |
| UAT-C03 | Print after checkout | After successful checkout → Yes to print | Print options shown (BT / USB / PDF) | Pending |
| UAT-C04 | Skip print | After checkout → No/skip print | Cart cleared; return to POS catalog | Pending |
| UAT-C05 | Submit failure retry | Simulate network drop after create; reopen app | "Retry Submit" button visible; retry succeeds | Pending |
| UAT-C06 | User isolation | Cart for User A; login as User B | User B sees empty cart | Pending |

### Group D — POS Return Mode

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-D01 | Create return | Open submitted invoice → Create Return | POS opens in Return mode with original items | Pending |
| UAT-D02 | Qty limit | Try to return more than original qty | System blocks; "Cannot exceed original quantity" | Pending |
| UAT-D03 | Return submit | Select qty, confirm payment → submit | Negative Sales Invoice created | Pending |
| UAT-D04 | Block double return | Try to return already-returned invoice | Return action disabled; "Credit note issued" shown | Pending |

### Group E — Sales Invoices

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-E01 | View invoice list | Open Sales Invoices | List shows invoices with status and amount | Pending |
| UAT-E02 | Search invoice | Type invoice ID in search | Matching invoice appears | Pending |
| UAT-E03 | Create new invoice | New → fill customer + items → Save | Draft invoice saved | Pending |
| UAT-E04 | Submit invoice | Open draft → Submit | Invoice submitted (status = Submitted) | Pending |
| UAT-E05 | Record payment | Submitted invoice → Pay | Payment entry created; outstanding reduces | Pending |
| UAT-E06 | Cancel invoice | Submitted → Cancel | Invoice cancelled (docstatus=2) | Pending |
| UAT-E07 | Amend invoice | Cancelled → Amend | New draft copy created for editing | Pending |
| UAT-E08 | Print invoice | Invoice detail → Print | Print options shown; thermal/PDF prints | Pending |
| UAT-E09 | Delete draft | Open draft → Delete | Invoice deleted from list | Pending |
| UAT-E10 | Real-time update | Submit invoice in ERPNext Desk while list open | List auto-refreshes showing new invoice | Pending |

### Group F — Purchase Invoices & POP

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-F01 | POP cart | Open POP → browse catalog → add items | Items in purchase cart | Pending |
| UAT-F02 | POP checkout | Fill supplier, warehouse → checkout | Purchase Invoice created | Pending |
| UAT-F03 | POP cart persists | Add items to POP, close app, reopen | POP cart restored | Pending |
| UAT-F04 | Create purchase invoice | Manual creation with supplier + items | Draft purchase invoice saved | Pending |
| UAT-F05 | Submit purchase | Submit draft purchase invoice | Invoice submitted to server | Pending |
| UAT-F06 | Purchase payment | Record payment on submitted invoice | Payment recorded; outstanding updated | Pending |
| UAT-F07 | Debit note | Create return on submitted purchase | Debit note created | Pending |

### Group G — Stock Taking

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-G01 | Create stock count | Open Ground Stock → New | Form opens with warehouse/item fields | Pending |
| UAT-G02 | Select item by code | Enter item code | Item name and system stock loaded | Pending |
| UAT-G03 | Scan item barcode | Tap scan, scan item | Item found and loaded | Pending |
| UAT-G04 | Enter ground qty | Fill Ground Qty = 50 | Form accepts value | Pending |
| UAT-G05 | Save as draft | Tap Save | Status = Draft; entry in list | Pending |
| UAT-G06 | Submit entry | Open draft → Submit | Status = Submitted; green badge shown | Pending |
| UAT-G07 | Cancel entry | Submitted → Cancel | Status = Cancelled; red badge shown | Pending |
| UAT-G08 | Status badge colors | View list with Draft, Submitted, Cancelled | Orange / Green / Red pills shown correctly | Pending |
| UAT-G09 | Batch item count | Select batch-tracked item | Batch field appears for entry | Pending |

### Group H — Items, Groups, Brands, Batches

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-H01 | Search items | Open Items → search by name | Results show matching items | Pending |
| UAT-H02 | Filter disabled | Toggle "Show Disabled" | Disabled items appear/disappear | Pending |
| UAT-H03 | View item detail | Tap item | Detail shows code, group, UOM, stock, price | Pending |
| UAT-H04 | Create item | New item → fill fields → Save | Item created and appears in list | Pending |
| UAT-H05 | Edit item | Open item → Edit → change name → Save | Name updated | Pending |
| UAT-H06 | Item barcode scan | Tap barcode icon in items search | Camera opens; scan finds item | Pending |
| UAT-H07 | Item group CRUD | Item Groups → New → fill → Save | Group created; visible in filter | Pending |
| UAT-H08 | Brand CRUD | Brands → New → fill → Save | Brand created; visible in filter | Pending |
| UAT-H09 | Batch create | Batches → New → fill item + expiry → Save | Batch created for item | Pending |

### Group I — Reports

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-I01 | Open reports | Drawer → Reports | 7 report cards displayed | Pending |
| UAT-I02 | Sales Summary by Item | Set company + date range → Run | Table with item-wise sales shown | Pending |
| UAT-I03 | Multi-select filter | Item Group filter → bottom sheet → Select All | All groups checked | Pending |
| UAT-I04 | Clear multi-select | Multi-select sheet → Clear | All cleared; sheet closes | Pending |
| UAT-I05 | Table row search | Run report → type keyword in search | Matching rows shown only | Pending |
| UAT-I06 | Excel export | Run report → Export Excel | File saved to device; notification shown | Pending |
| UAT-I07 | Stock Balance report | Set company + "Show Stock Balance Only" | Only non-zero rows shown | Pending |
| UAT-I08 | Available Batch | Set item + Include Expired → Run | Batch rows with expiry dates shown | Pending |
| UAT-I09 | Sales V2 paired filter | Set Field=Item Code, Value=specific item | Report filtered to that item | Pending |
| UAT-I10 | Customer report | Set Customer Group (multi) → Run | Rows per customer shown | Pending |
| UAT-I11 | Report timeout | Run large dataset | Result appears within 90s; no error | Pending |
| UAT-I12 | Required filter warning | Run report without required filter | "Please select Company" shown | Pending |
| UAT-I13 | Real-time refresh | Submit invoice while report open | Report auto-refreshes with new data | Pending |

### Group J — Printing

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-J01 | Setup BT printer | Printer Setup → scan → select | Printer saved as configured | Pending |
| UAT-J02 | Print BT receipt | POS checkout → print → Bluetooth | 58mm/80mm receipt prints on BT printer | Pending |
| UAT-J03 | Print USB receipt | USB printer connected, print | Receipt prints via USB OTG | Pending |
| UAT-J04 | Print PDF | Invoice → Print → PDF | PDF opens in system viewer | Pending |
| UAT-J05 | Server format print | Invoice → Print → select server format | Server-rendered format sends to printer | Pending |
| UAT-J06 | Footer text | Set footer in Printer Setup, print receipt | Footer text at bottom of receipt | Pending |
| UAT-J07 | Myanmar text receipt | Myanmar language, print receipt | Myanmar characters print correctly on thermal | Pending |
| UAT-J08 | Standalone receipt | Open Receipt Form, fill, print | Receipt printed without server submission | Pending |
| UAT-J09 | Paper size 58mm | Configure 58mm, print | Receipt width matches 58mm paper | Pending |
| UAT-J10 | Paper size 80mm | Configure 80mm, print | Receipt width matches 80mm paper | Pending |

### Group K — Customers, Suppliers, Territories

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-K01 | Create customer | Customers → New → fill name/phone/email → Save | Customer created; visible in list | Pending |
| UAT-K02 | Edit customer | Open customer → Edit → update email → Save | Email updated | Pending |
| UAT-K03 | Customer in POS | Created customer appears in POS user info lookup | Can select new customer during checkout | Pending |
| UAT-K04 | Create supplier | Suppliers → New → fill → Save | Supplier created | Pending |
| UAT-K05 | Territory hierarchy | Territories → view parent-child | Hierarchy displayed correctly | Pending |

### Group L — Theme & UX

| ID | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| UAT-L01 | Open Theme Studio | Drawer → Theme Studio | Color section list shown | Pending |
| UAT-L02 | Change primary color | Select primary → pick color | App colors update immediately | Pending |
| UAT-L03 | Reset theme | Theme Studio → Reset | Default BCN green theme restored | Pending |
| UAT-L04 | Hover clear button | Desktop/tablet: hover over filled text field | Clear (×) button appears; tap clears | Pending |
| UAT-L05 | Portrait usability | Use app in portrait on phone | All pages readable; no overflow | Pending |
| UAT-L06 | Landscape usability | Rotate device to landscape | Layout adapts; actions accessible | Pending |
| UAT-L07 | Myanmar language full | Switch to Myanmar; navigate all key pages | Myanmar text on all pages; no missing strings | Pending |

---

## 8. UAT Exit Criteria

- [ ] All Group A (Auth) UAT cases pass — login, session, logout
- [ ] All Group B+C (POS Catalog + Checkout) pass — end-to-end sale transaction complete
- [ ] All Group D (Return) pass — return flow works without duplicate invoices
- [ ] All Group E (Sales Invoice) lifecycle passes — CRUD + submit + cancel + print
- [ ] All Group G (Stock Taking) pass — create, submit, cancel, colored badges correct
- [ ] All Group I (Reports) critical cases pass — filters, run, export, multi-select
- [ ] All Group J (Printing) BT printer tests pass — thermal receipt prints correctly
- [ ] Myanmar language displays correctly on all pages (UAT-L07)
- [ ] No unhandled crash or freeze observed during any UAT scenario
- [ ] Release 0.4.1 scope confirmed; new feature requests logged to Release 0.5 backlog
- [ ] Business owner and technical lead sign off

---

## 9. Out of Scope (Release 0.5 Backlog)

| Feature | Reason Deferred |
|---|---|
| Offline submission queue with auto-sync | Requires new architecture layer |
| Connectivity monitoring banner | Requires connectivity_plus integration |
| Advanced dashboard analytics charts | Complex data aggregation |
| Multi-company support | ERPNext config dependency |
| Inventory transfer between warehouses | New doctype flow |
| Customer credit limit checking | Server-side validation required |
| Audio feedback on print | UX enhancement |
| App lock with biometrics | Security enhancement |
| Push notifications | FCM/APNs setup required |
| QR code generation in reports | External lib dependency |

---

## 10. Common Commands

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
dart analyze
flutter test
flutter run
flutter run --dart-define=SENTRY_DSN=your_dsn_here
```

---

## 11. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| INSTALL_FAILED_INSUFFICIENT_STORAGE | Emulator disk full | Clear emulator storage or use physical device |
| Localization key missing in UI | ARB edited but gen-l10n not run | Run flutter gen-l10n |
| Build errors after model change | build_runner output stale | Run build_runner with delete-conflicting-outputs |
| Report timeout after 90 seconds | Server script too slow | Check server performance; retry |
| POS catalog not updating | Old cached data | Pull to refresh or restart app |
| Printer not found | Bluetooth off or permissions denied | Enable BT; grant location and BT permissions |
| Myanmar text garbled on receipt | Font not embedded in ESC/POS | Check Myanmar font scale setting in Printer Setup |
| Cart missing after app update | Schema migration issue | Clear app data; rebuild cache |

---

## 12. Sign-Off

| Role | Name | Signature | Date |
|---|---|---|---|
| Business Owner | | | |
| Project Lead | | | |
| Functional Consultant | | | |
| Technical Lead | | | |
| QA Lead | | | |
