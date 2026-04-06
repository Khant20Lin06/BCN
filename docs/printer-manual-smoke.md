# Printer Manual Smoke

Use this checklist during release rehearsal on real hardware. The goal is to verify the end-to-end printer flows that widget and smoke tests cannot fully prove.

## Prerequisites

- Release candidate build installed on a real Android device
- Working ERP/Frappe server with at least one printable `Sales Invoice`
- One paired Bluetooth thermal printer with paper loaded
- One USB thermal printer with OTG connection and paper loaded
- At least one server print format that is valid for receipt output

## Bluetooth Thermal Printer

### Setup

1. Open a `Sales Invoice` detail page.
2. Tap `Print`.
3. Tap `Choose Thermal Printer`.
4. Verify the Bluetooth chooser opens.
5. Select the expected printer.
6. Verify the receipt format picker opens.
7. Choose a server receipt format.

Expected result:
- printer is saved
- no raw exception is shown

### Print From Sales Invoice

1. Open the same `Sales Invoice`.
2. Tap `Print`.
3. Tap `Print Receipt`.
4. If chooser appears, select the printer again.
5. Choose a receipt format if prompted.

Expected result:
- receipt prints successfully
- printer selection remains saved for the next print

### Print From POS Success

1. Complete a real POS checkout.
2. When the success dialog appears, tap `Yes`.

Expected result:
- print handoff opens from POS success
- receipt prints with the selected server format
- app returns to `POS`

### Recovery Check

1. Turn Bluetooth off or power off the printer.
2. Run `Print Receipt` again.

Expected result:
- user sees a retryable printer error
- app does not crash

## USB Thermal Printer

### Setup

1. Connect the USB thermal printer via OTG.
2. Open a `Sales Invoice` detail page.
3. Tap `Print`.
4. Tap `Choose USB Printer`.
5. Select the expected USB printer entry.

Expected result:
- chooser opens
- printer can be selected and saved

### Print From Sales Invoice

1. Stay on `Sales Invoice`.
2. Tap `Print`.
3. Tap `Print USB Receipt`.

Expected result:
- receipt prints successfully
- saved USB printer is reused

### Saved Printer Fallback

1. Disconnect the printer.
2. Try `Print USB Receipt` again.
3. Reconnect the printer.
4. Retry the action.

Expected result:
- app shows recoverable feedback when printer is unavailable
- app can recover once printer is reconnected

## Evidence To Capture

- One screenshot of Bluetooth chooser
- One screenshot of USB chooser
- One screenshot or photo of successful Bluetooth print
- One screenshot or photo of successful USB print
- Any retryable failure message if recovery was tested

## Record Results

Log pass/fail status in:
- [docs/qa-smoke-template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/qa-smoke-template.md)
- [docs/release-checklist.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/release-checklist.md)
