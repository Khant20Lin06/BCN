# QA Smoke Template

Use this template for release rehearsal, printer verification, or risky PR validation. Copy it into the PR body, release note, or QA ticket and fill each result.

## Build Context

- Build type:
- App version:
- Commit / branch:
- Server URL:
- Tester:
- Date:

## Device Matrix

| Device | Android Version | Role | Result | Notes |
|---|---|---|---|---|
| Primary phone |  | Cashier |  |  |
| Secondary phone / tablet |  | Admin |  |  |
| Bluetooth printer device |  | Cashier |  |  |
| USB printer device |  | Cashier |  |  |

## Auth And Navigation

| Check | Result | Notes |
|---|---|---|
| Server setup works with valid `https://` URL |  |  |
| Login works |  |  |
| Logout works |  |  |
| Cashier lands on POS |  |  |
| Admin lands on expected first home |  |  |
| Drawer items match role |  |  |
| Bottom nav matches role |  |  |

## POS Checkout

| Check | Result | Notes |
|---|---|---|
| POS catalog loads |  |  |
| Search works |  |  |
| Barcode scan works |  |  |
| Add to cart persists |  |  |
| Cart survives screen reopen |  |  |
| Check Out sheet opens |  |  |
| Payment method saves |  |  |
| Confirm payment creates and submits invoice |  |  |
| Submit-failed retry still works |  |  |
| Success print prompt opens |  |  |

## Sales Invoice And Reports

| Check | Result | Notes |
|---|---|---|
| Sales Invoice list loads |  |  |
| Sales Invoice detail opens |  |  |
| Print actions open from detail page |  |  |
| Available Batch Report loads |  |  |
| BCN Sales Summary by Item loads |  |  |
| BCN Stock Balance with Prices loads |  |  |
| BCN Sales Total by Customer with Invoice loads |  |  |
| Retry states render correctly |  |  |

## Theme And Persistence

| Check | Result | Notes |
|---|---|---|
| Theme Studio opens |  |  |
| Color picker works |  |  |
| Theme change persists after app restart |  |  |
| Secure storage recovery is clean on startup |  |  |

## Printer Manual Smoke

Reference:
- [docs/printer-manual-smoke.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/printer-manual-smoke.md)

| Check | Result | Notes |
|---|---|---|
| Bluetooth chooser opens |  |  |
| Bluetooth printer can be selected and saved |  |  |
| Bluetooth receipt format picker opens |  |  |
| Bluetooth receipt prints from Sales Invoice |  |  |
| Bluetooth receipt prints from POS success prompt |  |  |
| USB chooser opens |  |  |
| USB printer can be selected and saved |  |  |
| USB receipt prints from Sales Invoice |  |  |
| USB saved printer fallback works |  |  |
| Printer failure shows retryable feedback |  |  |

## Sign-off

- Engineering:
- QA:
- Release owner:
- Blocking issues:
- Evidence links / screenshots:
