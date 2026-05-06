# Stock Taking

This document describes the current `BCN Stock Taking` workflow implemented in the mobile app.

## Purpose

`BCN Stock Taking` is used for physical count entry against a selected warehouse and item. It is separate from the `Stock Balances` browsing screen.

The app flow is designed for:

- selecting a warehouse
- scanning or typing an item code
- fetching system stock from `Bin`
- entering counted quantity as `Ground Qty`
- saving the result into `BCN Stock Taking`

## Routes

- `/stock-taking` : list
- `/stock-taking/new` : create
- `/stock-taking/:id` : detail
- `/stock-taking/:id/edit` : edit

## Permissions

The screen follows the app permission resolver for:

- read
- create
- write
- delete

Users without the corresponding permission will see the restricted actions removed or blocked.

## List Screen Behavior

The list screen supports:

- search by stock taking document id, item, or warehouse
- QR / barcode scan beside the search bar
- pull to refresh
- open detail page
- add new stock taking entry

### Search

Typed search uses debounced API filtering.

Search currently applies `or_filters` against:

- `name`
- `item`
- `warehouse`

### Scan from List

Tapping the scan icon opens the shared barcode / QR scanner.

When a code is scanned:

1. the code is written into the search field
2. the app triggers immediate list search
3. the list reloads through the same API path as typed search

## Create / Edit Form

The form supports:

- warehouse selection
- item search
- item barcode / QR scan
- stock balance auto-fill
- ground quantity entry
- transaction date
- transaction time

### Default Values

On create:

- transaction date defaults to today
- transaction time defaults to current time
- the app tries to resolve a default warehouse from the user's default POS profile

### Warehouse

Warehouse is required before item lookup.

If the user tries to search or scan an item without selecting a warehouse, the app shows an error and blocks the lookup.

### Item Search

The item field follows the same general UX direction as Sales Invoice and Purchase Invoice selectors:

- initial options can load for the selected warehouse
- typed search filters through API-backed item lookup
- selecting an item resolves the stock record for the selected warehouse

### Scan from Form

The scan icon near the `Item` field opens the shared scanner.

When a code is scanned:

1. the code is placed into the item field
2. the app searches stock for that code inside the selected warehouse
3. if found, `Stock Balance` is auto-filled
4. if not found, the app shows a stock-not-found message

## Stock Balance Lookup

The app does not ask the user to type `Stock Balance`.

Instead, it fetches system quantity from the selected warehouse context using stock-balance lookup backed by `Bin`.

The resolved quantity is written into:

- `Stock Balance`

The user then manually enters:

- `Ground Qty`

## Saved Fields

The app currently saves these fields into `BCN Stock Taking`:

- `warehouse`
- `item`
- `stock_balance`
- `ground_qty`
- `transaction_date`
- `transaction_time`

## API Assumptions

The current mobile mapping assumes the ERPNext / Frappe doctype exposes these field names exactly:

- `warehouse`
- `item`
- `stock_balance`
- `ground_qty`
- `transaction_date`
- `transaction_time`

If the server uses different field names, the mobile payload mapping must be updated.

The current list query also assumes:

- `name` is available
- `item` is available
- `warehouse` is available
- `modified` can be used for ordering

## Status Handling

The mobile app does not depend on a queryable `status` field.

If `status` is unavailable in list queries, status-like display is derived from:

- `docstatus`

This prevents the `Field not permitted in query: status` error on installations where `status` is not queryable.

## Known Implementation Notes

- Some environments may return `name` as an integer-like autoname. The mobile mapper converts it safely to string for UI use.
- Item lookup is warehouse-aware and should be tested with real warehouse data.
- Scan behavior is shared with the rest of the app through the common scanner page.

## Troubleshooting

### No stock found after scan or search

Possible causes:

- no warehouse selected
- item is not present in the selected warehouse
- barcode does not match any item code or item barcode
- `Bin` data is missing or out of sync

### Save fails

Possible causes:

- server field names do not match the mobile payload
- user does not have create / write permission
- required fields or doctype validations differ from mobile assumptions

### List fails to load

Check:

- field permissions on `BCN Stock Taking`
- whether queried list fields are permitted
- whether the doctype name and API path match the installation

## Suggested Manual QA

1. Open `Stock Taking` list.
2. Confirm list load works without query field errors.
3. Tap `Add`.
4. Select a warehouse.
5. Search an item by typing.
6. Verify `Stock Balance` auto-fills.
7. Scan a barcode and verify the same lookup path works.
8. Enter `Ground Qty`.
9. Save the record.
10. Reopen it from the list and verify detail / edit behavior.
