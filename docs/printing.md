# Printing

This app supports multiple print paths and keeps print orchestration in one place.

## Source of Truth

- Coordinator: [print_action_coordinator.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/controllers/print_action_coordinator.dart)
- Entry helper: [sales_invoice_print_actions.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/utils/sales_invoice_print_actions.dart)
- Server PDF service: [sales_invoice_pdf_service.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/core/printing/sales_invoice_pdf_service.dart)
- Bluetooth service: [thermal_receipt_service.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/core/printing/thermal_receipt_service.dart)
- USB service: [usb_receipt_service.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/core/printing/usb_receipt_service.dart)
- Picker sheets: [printing_option_sheets.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/core/printing/printing_option_sheets.dart)

## High-Level Flow

1. A screen requests printing for a `SalesInvoiceEntity`.
2. The coordinator shows the print action sheet.
3. Depending on the selected action, the coordinator may ask for:
   - server print format
   - Bluetooth printer
   - USB printer
4. The chosen service runs the print/share action.
5. Failures are surfaced with shared app retry feedback.

## Supported Actions

- `Print A4 / PDF`
- `Share PDF`
- `Print Server PDF`
- `Print Receipt`
- `Choose Thermal Printer`
- `Print USB Receipt`
- `Choose USB Printer`

Exact labels come from the print option sheets.

## Server Print Formats

Server print formats are fetched from the server PDF service. This keeps print format selection aligned with ERPNext/Frappe server configuration instead of hardcoding app-side templates.

Used for:

- A4/system print
- share PDF
- Bluetooth receipt path

## Bluetooth Flow

Bluetooth printing is coordinated through:

- saved preferred printer
- saved preferred server receipt format
- Bluetooth readiness and discovery checks

Current pattern:

1. Choose printer
2. Choose server receipt format
3. Fetch server PDF bytes
4. Print using the Bluetooth service

If printer selection or printing fails, the coordinator surfaces a retryable error message.

## USB Flow

USB flow uses saved preferred USB printer when available. If none is saved:

1. chooser opens
2. user picks a printer
3. selection is saved
4. print is attempted

## POS Success Printing

POS checkout success eventually routes into the same printing system. This is intentional. The app should not maintain a separate print flow for POS and Sales Invoice when both print the same invoice.

## Maintenance Rules

- Add new print actions in the coordinator first
- Keep UI sheets simple and stateless when possible
- Keep printer/device persistence in storage-backed services
- Prefer server print formats over app-side hardcoded invoice layouts
- Route all final user-facing print errors through shared app feedback

## Smoke Tests

Before release:

1. system PDF print
2. share PDF
3. choose thermal printer
4. print thermal receipt
5. choose USB printer
6. print USB receipt

Use the release checklist for the full sequence.
For real devices, follow:
- [docs/printer-manual-smoke.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/printer-manual-smoke.md)
- [docs/qa-smoke-template.md](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/docs/qa-smoke-template.md)
