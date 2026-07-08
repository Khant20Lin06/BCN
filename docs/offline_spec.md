# BCN Eazy POS — Offline Feature
## Requirements Specification | UAT Checklist | Test Cases

**Document Type:** Feature Requirements Specification (FRS)
**Prepared for:** BCN Eazy POS Mobile — Offline Mode Release
**Updated:** 2026-06-04

---

| Document | Version | Status |
|---|---|---|
| Offline Feature Spec | Draft 1.0 | In Review |

---

## 1. Executive Summary

BCN Eazy POS Mobile currently supports local cart persistence and draft recovery, but requires an active internet connection to create or submit invoices. This document specifies the full **Offline Mode** feature set for the next release, covering:

- Offline detection and UI state management
- Item catalog offline browsing (already partial — needs formalization)
- POS/POP cart composition offline (already partial — needs formalization)
- Offline submission queue (new)
- Background sync on reconnection (new)
- Conflict resolution strategy (new)
- Data freshness indicators (new)

The goal is that a cashier with no internet can complete an entire sales transaction, and the invoice is automatically submitted when the device reconnects.

---

## 2. Current State (As-Is)

### 2.1 What Already Works Offline

| Capability | Storage Location | Notes |
|---|---|---|
| Browse cached items | `CachedItems` (Drift/SQLite) | Read-only; stale stock data |
| Add items to POS cart | `PosCarts` + `PosCartLines` | Full local persistence |
| Add items to POP cart | `PopCarts` + `PopCartLines` | Full local persistence |
| Fill checkout form | `PosCarts.customer/warehouse/date` | Persists locally |
| View saved draft | `PosCarts.status` | Draft survives app restart |
| App settings/preferences | `SecureStorage` | Locale, printer, theme |

### 2.2 What Fails Offline

| Capability | Failure Reason | Impact |
|---|---|---|
| Create sales invoice | POST to Frappe API required | Cashier blocked at checkout |
| Submit sales invoice | action=submit API call required | Invoice stuck as draft |
| Real-time stock check | Server Bin API required | No live stock warnings |
| Fetch new item pages | Server API required | Only cached items visible |
| Batch availability check | Server API required | Batch field unvalidated |
| Customer lookup | Server API required | Can't search new customers |
| Price list fetch | Server API required | Rate may be stale |

### 2.3 Current Local DB Schema (Drift)

| Table | Purpose | Key Fields |
|---|---|---|
| `CachedItems` | Item catalog cache | id, itemCode, itemName, stockUom, modified |
| `PosCarts` | POS cart header | id, userId, customer, warehouse, status, serverInvoiceId |
| `PosCartLines` | POS cart line items | cartId, itemCode, qty, rate, uom, batch |
| `PopCarts` | POP cart header | id, userId, supplier, warehouse, status, serverInvoiceId |
| `PopCartLines` | POP cart line items | cartId, itemCode, qty, rate, uom |
| `PosCatalogCacheEntries` | Paginated catalog cache | cacheKey, sortOrder, full item snapshot |

---

## 3. Offline Feature Requirements (To-Be)

### 3.1 REQ-CONN — Connectivity Monitoring

| ID | Requirement | Priority |
|---|---|---|
| REQ-CONN-01 | App must detect network connectivity changes in real time using `connectivity_plus` package | Must Have |
| REQ-CONN-02 | App must expose a global `isOnline` state accessible to all pages and controllers | Must Have |
| REQ-CONN-03 | When connectivity is lost, app must immediately switch to Offline Mode without crashing | Must Have |
| REQ-CONN-04 | When connectivity is restored, app must switch back to Online Mode and trigger sync | Must Have |
| REQ-CONN-05 | App must check actual internet reachability (HTTP ping), not just interface status | Should Have |

### 3.2 REQ-UI — Offline UI Indicators

| ID | Requirement | Priority |
|---|---|---|
| REQ-UI-01 | A persistent banner/chip must be shown at the top of every page when app is offline | Must Have |
| REQ-UI-02 | Offline banner must display: "Offline — changes will sync when reconnected" | Must Have |
| REQ-UI-03 | Online-only actions (submit, create on server) must be visually disabled with tooltip | Must Have |
| REQ-UI-04 | When reconnected, banner must disappear and a "Syncing..." indicator must appear briefly | Must Have |
| REQ-UI-05 | Queued transaction count must be shown in offline banner (e.g., "2 pending transactions") | Should Have |
| REQ-UI-06 | POS cart checkout button must show "Queue for Sync" label instead of "Check Out" when offline | Must Have |

### 3.3 REQ-CATALOG — Offline Item Catalog

| ID | Requirement | Priority |
|---|---|---|
| REQ-CAT-01 | Item catalog must be fully browsable from local cache when offline | Must Have |
| REQ-CAT-02 | Search, filter by item group, and sort must work on local cache without server | Must Have |
| REQ-CAT-03 | Cached item data must include: code, name, group, UOM, standard rate, batch flag, serial flag | Must Have |
| REQ-CAT-04 | Cache must store a `cachedAt` timestamp visible to users as "Last updated: X" | Must Have |
| REQ-CAT-05 | App must show a stale-data warning if cache is older than 24 hours | Should Have |
| REQ-CAT-06 | When online, app must auto-refresh item cache in the background silently | Must Have |
| REQ-CAT-07 | Manual "Refresh Catalog" action must be available from POS page | Must Have |
| REQ-CAT-08 | Stock quantity shown offline must be clearly marked as "(Offline — may be outdated)" | Must Have |

### 3.4 REQ-CART — Offline Cart Composition

| ID | Requirement | Priority |
|---|---|---|
| REQ-CART-01 | Cashier must be able to add, edit, and remove items from POS cart while offline | Must Have |
| REQ-CART-02 | Cart must persist between app restarts (already implemented — formalize) | Must Have |
| REQ-CART-03 | Cart must be scoped to `username` key to support multiple users on same device | Must Have |
| REQ-CART-04 | Checkout form fields (customer, warehouse, payment mode, date) must be fillable offline | Must Have |
| REQ-CART-05 | Stock warnings must still display using cached stock data when offline | Should Have |
| REQ-CART-06 | POP cart must support same offline composition capability as POS cart | Must Have |

### 3.5 REQ-QUEUE — Offline Submission Queue

| ID | Requirement | Priority |
|---|---|---|
| REQ-QUEUE-01 | When cashier taps "Check Out" offline, the complete cart snapshot must be saved to an offline queue | Must Have |
| REQ-QUEUE-02 | Queue must persist in local SQLite (`OfflineQueue` table) across app restarts | Must Have |
| REQ-QUEUE-03 | Queue entries must store: cart snapshot (JSON), timestamp, status, retry count, last error | Must Have |
| REQ-QUEUE-04 | Queue status must be: `pending`, `syncing`, `synced`, `failed` | Must Have |
| REQ-QUEUE-05 | On reconnection, app must auto-process all `pending` entries in FIFO order | Must Have |
| REQ-QUEUE-06 | Each queue entry must attempt create + submit (2-stage) before marking synced | Must Have |
| REQ-QUEUE-07 | If create fails, entry status = `failed`; cashier must be notified with error detail | Must Have |
| REQ-QUEUE-08 | If create succeeds but submit fails, entry must be retried from submit stage only (idempotent) | Must Have |
| REQ-QUEUE-09 | Max retry attempts = 3; after 3 failures, entry = `failed`, manual review required | Must Have |
| REQ-QUEUE-10 | User must be able to view queue entries from a "Pending Sync" screen | Should Have |
| REQ-QUEUE-11 | User must be able to manually retry or delete a failed queue entry | Should Have |
| REQ-QUEUE-12 | Successfully synced entries must be removed from queue after 24 hours | Should Have |

### 3.6 REQ-SYNC — Background Sync on Reconnection

| ID | Requirement | Priority |
|---|---|---|
| REQ-SYNC-01 | Sync must start automatically within 3 seconds of connectivity restoration | Must Have |
| REQ-SYNC-02 | Sync must process queue entries sequentially (FIFO, one at a time) | Must Have |
| REQ-SYNC-03 | Sync must not block UI; must run in background isolate or async task | Must Have |
| REQ-SYNC-04 | Sync must show progress: "Syncing 1 of 3 transactions..." | Should Have |
| REQ-SYNC-05 | On sync complete, cashier must receive a success notification | Must Have |
| REQ-SYNC-06 | Sync must also refresh item catalog (silent background update) | Should Have |
| REQ-SYNC-07 | If device goes offline again mid-sync, current entry must be rolled back to `pending` | Must Have |
| REQ-SYNC-08 | Sync log must be accessible for troubleshooting (last 50 sync events) | Should Have |

### 3.7 REQ-CONFLICT — Conflict Resolution

| ID | Requirement | Priority |
|---|---|---|
| REQ-CONF-01 | If an item was disabled on server since it was added to offline cart, flag the line with a warning on sync | Must Have |
| REQ-CONF-02 | If stock is insufficient at sync time, invoice must still be created as draft (no auto-block) | Must Have |
| REQ-CONF-03 | If customer was deleted from server, sync must fail with error "Customer not found" | Must Have |
| REQ-CONF-04 | If price changed on server since offline cart was built, use cached rate (last-known-good) | Should Have |
| REQ-CONF-05 | Conflict errors must be shown clearly per queue entry, not as generic errors | Must Have |

### 3.8 REQ-DATA — Data Freshness & TTL

| ID | Requirement | Priority |
|---|---|---|
| REQ-DATA-01 | `CachedItems` must store a `cachedAt` timestamp per item | Must Have |
| REQ-DATA-02 | Cache freshness threshold: items older than 24 hours show stale warning | Should Have |
| REQ-DATA-03 | Full catalog re-sync must occur on every app launch when online | Must Have |
| REQ-DATA-04 | POS catalog cache entries must be invalidated when item data changes (realtime event) | Should Have |
| REQ-DATA-05 | User must be able to force-clear and reload item cache from Settings | Should Have |

---

## 4. New DB Schema Requirements

### 4.1 New Table: `OfflineQueue`

| Column | Type | Description |
|---|---|---|
| id | TEXT (PK) | UUID v4 |
| userId | TEXT | Scoped to user |
| queueType | TEXT | `pos_invoice` / `pop_invoice` |
| cartSnapshot | TEXT | Full cart JSON snapshot |
| status | TEXT | pending / syncing / synced / failed |
| retryCount | INTEGER | 0–3 |
| serverInvoiceId | TEXT NULLABLE | Set after Stage 1 succeeds |
| lastError | TEXT NULLABLE | Last failure message |
| createdAt | INTEGER | Unix timestamp (ms) |
| updatedAt | INTEGER | Unix timestamp (ms) |

### 4.2 Modified Table: `CachedItems`

| Added Column | Type | Description |
|---|---|---|
| cachedAt | INTEGER | Unix timestamp when item was cached |
| standardRate | REAL | Cached selling rate |
| isStale | BOOLEAN | Computed: cachedAt older than 24h |

---

## 5. Technical Architecture

### 5.1 Connectivity Layer

```
ConnectivityService (new)
  ├── connectivity_plus plugin → interface status
  ├── HTTP ping check (GET /api/ping) → actual reachability
  ├── Stream<ConnectivityStatus> → global provider
  └── ConnectivityStatus: online | offline | checking
```

### 5.2 Offline Queue Flow

```
Cashier taps "Queue for Sync" (offline)
        │
        ▼
OfflineQueueService.enqueue(cartSnapshot)
        │
        ▼
OfflineQueue table → status: pending
        │
   (device reconnects)
        │
        ▼
SyncService.processQueue()  ← triggered by ConnectivityService
        │
        ├─ For each pending entry (FIFO):
        │      ├─ Stage 1: createInvoice() → save serverInvoiceId
        │      └─ Stage 2: submitInvoice() → mark synced
        │
        └─ Notify user on completion
```

### 5.3 State Diagram

```
[Draft] ──(offline checkout)──► [Queued-Pending]
   │                                    │
   │                              (reconnect)
   │                                    │
   │                             [Syncing]
   │                              │      │
   │                        (success)  (fail)
   │                              │      │
   │                          [Synced] [Failed]
   │                                       │
   └──────────────────────────────► (manual retry or delete)
```

### 5.4 Dependency to Add

```yaml
# pubspec.yaml additions
connectivity_plus: ^6.0.0      # Network connectivity detection
```

---

## 6. UAT Checklist

### 6.1 UAT Entry Criteria

- [ ] Test device has WiFi/mobile data that can be turned off during test
- [ ] At least 5 items are cached in the app before offline tests
- [ ] At least one POS Profile is configured with warehouse and customer
- [ ] Frappe server is accessible initially (for cache warm-up)
- [ ] App version with Offline Mode feature is installed on test device
- [ ] Multiple test user accounts available (to test user isolation)

### 6.2 UAT Test Scenarios

#### Group A — Connectivity Detection

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-01 | Offline banner appears | Turn off WiFi/data while on POS page | Orange offline banner appears at top within 2 seconds | Pending |
| UAT-OFF-02 | Online banner disappears | Turn WiFi back on | Offline banner disappears; "Back online" message shown briefly | Pending |
| UAT-OFF-03 | Pending count in banner | Queue 2 invoices offline, check banner | Banner shows "2 pending transactions" | Pending |
| UAT-OFF-04 | No crash on disconnect | Disconnect internet during active operation | No crash; app continues with offline state | Pending |

#### Group B — Offline Item Catalog

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-05 | Browse catalog offline | Go offline, open POS catalog | Items load from cache; no error | Pending |
| UAT-OFF-06 | Search offline | Go offline, type item name in search | Filtered results from local cache shown | Pending |
| UAT-OFF-07 | Filter by group offline | Go offline, select item group filter | Items filtered correctly from cache | Pending |
| UAT-OFF-08 | Stale data warning | Set device clock 25h forward, open POS | "Catalog may be outdated — last updated X" warning shown | Pending |
| UAT-OFF-09 | Cache timestamp visible | Open POS page | "Last updated: DD/MM/YYYY HH:MM" shown somewhere | Pending |
| UAT-OFF-10 | Stock label "(Offline)" | Go offline, view item with stock | Stock qty shows with "(Offline)" label | Pending |

#### Group C — Offline Cart Composition

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-11 | Add items offline | Go offline, add 3 items to cart | Items appear in cart correctly | Pending |
| UAT-OFF-12 | Edit qty offline | Go offline, change item qty in cart | Qty and total update correctly | Pending |
| UAT-OFF-13 | Remove item offline | Go offline, swipe to remove item | Item removed from cart | Pending |
| UAT-OFF-14 | Fill checkout form offline | Go offline, fill customer, warehouse, date | Form values saved | Pending |
| UAT-OFF-15 | Cart survives restart | Go offline, add items, force-close app, reopen | Cart restored with all items intact | Pending |
| UAT-OFF-16 | User isolation | Log in as User A (offline cart), switch to User B | User B sees empty cart; User A cart preserved | Pending |

#### Group D — Offline Queue

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-17 | Queue invoice offline | Go offline, fill cart, tap "Queue for Sync" | Confirmation shown: "Invoice queued for sync" | Pending |
| UAT-OFF-18 | Multiple queue entries | Go offline, queue 3 separate invoices | Queue shows 3 pending entries | Pending |
| UAT-OFF-19 | Queue persists on restart | Queue invoice offline, force-close app, reopen | Queue still shows pending entries | Pending |
| UAT-OFF-20 | View pending queue | Tap "Pending Sync" from drawer/POS page | List of pending invoices shown with status | Pending |
| UAT-OFF-21 | Queue disabled action | Online: try to submit — only submit button, no queue option | "Queue for Sync" button not shown when online | Pending |

#### Group E — Auto Sync on Reconnection

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-22 | Auto sync triggers | Queue 1 invoice offline, turn WiFi on | Sync starts automatically within 3 seconds | Pending |
| UAT-OFF-23 | Sync success notification | Sync completes | Toast: "1 invoice synced successfully" | Pending |
| UAT-OFF-24 | Sync multiple entries | Queue 3 invoices offline, reconnect | All 3 sync in order; 3 invoices created in ERPNext | Pending |
| UAT-OFF-25 | Syncing indicator | Reconnect with queue | "Syncing 1 of 3..." progress shown | Pending |
| UAT-OFF-26 | Synced entry in ERPNext | After sync, open ERPNext Desk | Corresponding Sales Invoice exists in Submitted state | Pending |
| UAT-OFF-27 | Cart cleared after sync | After successful sync | Local cart is cleared; POS returns to empty state | Pending |
| UAT-OFF-28 | Catalog refreshes on sync | After sync completes | Item stock data refreshed from server | Pending |

#### Group F — Sync Failure & Retry

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-29 | Sync failure shown | Queue invoice, reconnect with invalid customer | Sync fails; error shown: "Customer not found" | Pending |
| UAT-OFF-30 | Failed entry stays in queue | Sync fails on one entry | Failed entry shown in queue with error detail | Pending |
| UAT-OFF-31 | Manual retry | Tap Retry on failed entry | App retries submission | Pending |
| UAT-OFF-32 | Disconnect mid-sync | Queue 3 invoices, reconnect, immediately disconnect | First entry may complete; others revert to pending | Pending |
| UAT-OFF-33 | Max retry reached | Force 3 consecutive failures | Entry marked "Failed — manual review required" | Pending |
| UAT-OFF-34 | Delete failed entry | Tap Delete on failed queue entry | Entry removed; no invoice created on server | Pending |

#### Group G — Conflict Resolution

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-35 | Disabled item in queue | Queue cart with item X, disable item X on server, reconnect | Invoice created as draft; item line flagged with warning | Pending |
| UAT-OFF-36 | Insufficient stock at sync | Queue cart with qty > stock, reconnect | Invoice created (no stock block); cashier notified | Pending |
| UAT-OFF-37 | Deleted customer | Queue cart with customer A, delete customer A, reconnect | Sync fails with "Customer not found"; entry = failed | Pending |

#### Group H — Data Freshness

| ID | Scenario | Steps | Expected | Status |
|---|---|---|---|---|
| UAT-OFF-38 | Manual catalog refresh | Online, tap "Refresh Catalog" | Items refreshed; "Last updated" timestamp updates | Pending |
| UAT-OFF-39 | Background refresh on launch | Launch app online | Catalog silently refreshed in background | Pending |
| UAT-OFF-40 | Force clear cache | Settings → Clear Item Cache | Cache cleared; catalog reloads from server | Pending |

---

## 7. Test Cases (Detailed)

### TC-OFF-001 — Connectivity Detection and Banner

**Priority:** Critical
**Preconditions:** App open on POS page, WiFi enabled

| Step | Action | Expected Result |
|---|---|---|
| 1 | Verify POS page loaded normally | Items visible, no offline banner |
| 2 | Turn off device WiFi | — |
| 3 | Wait up to 3 seconds | Orange/red offline banner appears at top |
| 4 | Read banner text | "Offline — changes will sync when reconnected" |
| 5 | Navigate to Customers page | Banner still visible on new page |
| 6 | Turn WiFi back on | — |
| 7 | Wait up to 3 seconds | Banner disappears; brief "Back online" shown |
| 8 | Verify normal operation | Items load; search works |

**Pass criteria:** Banner appears within 3s of disconnect; disappears within 3s of reconnect

---

### TC-OFF-002 — Complete Offline POS Transaction

**Priority:** Critical
**Preconditions:** Item catalog cached (at least 3 items), POS profile configured

| Step | Action | Expected Result |
|---|---|---|
| 1 | Warm up: go online, open POS, verify items load | Items visible |
| 2 | Turn off WiFi | Offline banner appears |
| 3 | Search for "Paracap" | Results appear from cache |
| 4 | Tap item → Add To Cart (qty=2) | Item in cart, qty=2 |
| 5 | Add second item (qty=1) | Cart shows 2 line items |
| 6 | Tap Check Out | Checkout form opens |
| 7 | Verify button label | Button shows "Queue for Sync" (not "Check Out") |
| 8 | Fill customer, payment mode, date | Fields accept values |
| 9 | Tap "Queue for Sync" | Success message: "Invoice queued for sync" |
| 10 | Verify cart cleared | Cart is empty |
| 11 | Open "Pending Sync" page | 1 pending entry shown |
| 12 | Check entry details | Customer, item count, total visible |

**Pass criteria:** Entire flow completes offline; queue entry created with correct cart data

---

### TC-OFF-003 — Auto Sync After Reconnection

**Priority:** Critical
**Preconditions:** TC-OFF-002 completed (1 pending queue entry)

| Step | Action | Expected Result |
|---|---|---|
| 1 | Verify offline banner and "1 pending" count | Shown correctly |
| 2 | Turn WiFi back on | — |
| 3 | Wait up to 5 seconds | Sync starts automatically |
| 4 | Observe sync indicator | "Syncing 1 of 1 transactions..." shown |
| 5 | Wait for sync completion | Success notification shown |
| 6 | Open "Pending Sync" page | Queue is empty (or entry shows "Synced") |
| 7 | Open ERPNext Desk → Sales Invoices | New submitted invoice exists |
| 8 | Verify invoice data | Customer, items, qty, rate match what was queued |
| 9 | Verify POS cart | Cart is empty |

**Pass criteria:** Invoice automatically created and submitted in ERPNext with correct data

---

### TC-OFF-004 — Multiple Queued Invoices Sync in Order

**Priority:** High
**Preconditions:** Device offline, item catalog cached

| Step | Action | Expected Result |
|---|---|---|
| 1 | Go offline | Offline banner shown |
| 2 | Queue Invoice A (Customer: Walk In, 2 items) | 1 pending entry |
| 3 | Queue Invoice B (Customer: Walk In, 1 item) | 2 pending entries |
| 4 | Queue Invoice C (Customer: Walk In, 3 items) | 3 pending entries |
| 5 | Banner shows | "3 pending transactions" |
| 6 | Turn WiFi on | — |
| 7 | Observe sync order | Invoice A syncs first, then B, then C |
| 8 | Wait for all to complete | Success: "3 invoices synced successfully" |
| 9 | Verify in ERPNext | Invoices A, B, C exist in order |

**Pass criteria:** All 3 invoices synced in FIFO order; all appear in ERPNext

---

### TC-OFF-005 — Cart Persistence Across App Restart

**Priority:** High
**Preconditions:** Device offline or online

| Step | Action | Expected Result |
|---|---|---|
| 1 | Add 3 items to POS cart | Cart has 3 items |
| 2 | Fill checkout info (customer, warehouse) | Fields filled |
| 3 | Force-close the app (swipe away) | — |
| 4 | Reopen the app | — |
| 5 | Navigate to POS | — |
| 6 | Open cart | All 3 items still present with correct qty/rate |
| 7 | Verify checkout form | Customer and warehouse pre-filled |

**Pass criteria:** Cart and checkout form fully restored after app restart

---

### TC-OFF-006 — User Isolation in Cart

**Priority:** High
**Preconditions:** Two user accounts available (userA, userB)

| Step | Action | Expected Result |
|---|---|---|
| 1 | Login as userA | — |
| 2 | Go offline | — |
| 3 | Add 2 items to cart for userA | Cart has 2 items |
| 4 | Logout | — |
| 5 | Login as userB | — |
| 6 | Navigate to POS | — |
| 7 | Open cart | Cart is empty (userB has no items) |
| 8 | Add 1 item for userB | Cart has 1 item |
| 9 | Logout, login as userA | — |
| 10 | Open cart | userA's 2 items restored |

**Pass criteria:** Each user's cart is completely isolated

---

### TC-OFF-007 — Sync Failure: Invalid Customer

**Priority:** High
**Preconditions:** Queue entry with a customer that will be deleted from server

| Step | Action | Expected Result |
|---|---|---|
| 1 | Go offline | Offline mode |
| 2 | Set customer = "Test Delete Customer" in checkout | — |
| 3 | Queue the invoice | 1 pending entry |
| 4 | In ERPNext Desk, delete "Test Delete Customer" | Customer removed from server |
| 5 | Turn WiFi on to trigger sync | — |
| 6 | Wait for sync attempt | — |
| 7 | Observe sync result | Sync fails; error: "Customer not found" |
| 8 | Open Pending Sync page | Entry shows "Failed" status with error text |
| 9 | Tap Retry | Retry attempted |
| 10 | Retry fails again | Entry remains failed |
| 11 | Tap Delete entry | Entry removed from queue |
| 12 | Verify ERPNext | No orphan invoice created |

**Pass criteria:** Failure is graceful; error message is specific; manual delete works

---

### TC-OFF-008 — Disconnect During Sync

**Priority:** Medium
**Preconditions:** 3 pending queue entries

| Step | Action | Expected Result |
|---|---|---|
| 1 | Verify 3 pending entries | — |
| 2 | Turn WiFi on | Sync begins |
| 3 | Immediately turn WiFi off again | — |
| 4 | Wait 5 seconds | — |
| 5 | Check pending queue | First entry may be "Synced" if it completed; others remain "Pending" |
| 6 | Turn WiFi on | Sync resumes from pending entries |
| 7 | Wait for completion | Remaining invoices synced |

**Pass criteria:** No duplicate invoices; pending entries retry correctly; no data corruption

---

### TC-OFF-009 — Stale Catalog Warning

**Priority:** Medium
**Preconditions:** Item cache exists; simulate old cache (change cachedAt > 24h ago in DB)

| Step | Action | Expected Result |
|---|---|---|
| 1 | Set cache timestamp to 25 hours ago (via debug or wait) | — |
| 2 | Go offline | — |
| 3 | Open POS catalog | Items load from cache |
| 4 | Check UI | Warning: "Catalog may be outdated — last updated [timestamp]" |
| 5 | Go online | — |
| 6 | Warning disappears after background refresh | Catalog refreshed; new timestamp shown |

**Pass criteria:** Stale warning shown; disappears after refresh

---

### TC-OFF-010 — Offline + POP Cart

**Priority:** Medium
**Preconditions:** POP module accessible, items cached

| Step | Action | Expected Result |
|---|---|---|
| 1 | Go offline | Offline banner shown |
| 2 | Open POP module | Catalog loads from cache |
| 3 | Add 2 items to POP cart | Items in cart |
| 4 | Fill supplier, warehouse, date | Form accepts values |
| 5 | Tap "Queue for Sync" | Entry queued |
| 6 | Reconnect | Sync triggers |
| 7 | Wait for completion | Purchase Invoice created in ERPNext |

**Pass criteria:** POP offline queue works same as POS

---

## 8. Out of Scope (Future Release)

| Feature | Reason |
|---|---|
| Full offline Sales Invoice Form (manual entry) | Complex conflict resolution; scoped to POS/POP flow only |
| Offline Stock Taking submission | Separate feature; stock validation requires server |
| Offline Customer creation | Risk of duplicate customers; requires server dedup |
| Offline Report generation | Reports are server-computed scripts |
| Multi-device sync | Requires CRDT or server-side merge; out of scope |
| Offline receipt printing | Thermal print works; PDF requires server |

---

## 9. Sign-Off

| Role | Name | Signature | Date |
|---|---|---|---|
| Business Owner | | | |
| Project Lead | | | |
| Technical Lead | | | |
| QA Lead | | | |
