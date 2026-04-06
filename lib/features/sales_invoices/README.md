# Sales Invoices Feature

This feature owns invoice CRUD flows and invoice printing orchestration.

## Main Files

- List page: [sales_invoice_list_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/pages/sales_invoice_list_page.dart)
- Form page: [sales_invoice_form_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/pages/sales_invoice_form_page.dart)
- Detail page: [sales_invoice_detail_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/pages/sales_invoice_detail_page.dart)
- Controller: [sales_invoices_controller.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/controllers/sales_invoices_controller.dart)
- Print coordinator: [print_action_coordinator.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/controllers/print_action_coordinator.dart)
- Print entry helper: [sales_invoice_print_actions.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/sales_invoices/presentation/utils/sales_invoice_print_actions.dart)

## Responsibilities

- invoice list/detail/form operations
- create and submit invoice payloads
- price and stock validation helpers reused by POS
- printing entry points for invoice pages and POS success flow

## Maintenance Rules

- keep invoice API orchestration in the controller layer
- keep printing orchestration in the print coordinator
- do not duplicate POS checkout logic inside invoice pages
- prefer shared feedback and shared picker sheets over page-specific dialogs
