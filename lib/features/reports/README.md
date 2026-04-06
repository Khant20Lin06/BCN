# Reports Feature

This feature owns report definitions, filter seed loading, report data loading, and shared report UI.

## Main Files

- Generic report page: [frappe_report_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/presentation/pages/frappe_report_page.dart)
- Available Batch custom page: [available_batch_report_page.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/presentation/pages/available_batch_report_page.dart)
- Shared filter panel: [report_filter_panel.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/presentation/widgets/report_filter_panel.dart)
- Shared table renderer: [report_table_view.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/presentation/widgets/report_table_view.dart)
- Shared empty state: [report_empty_state.dart](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/lib/features/reports/presentation/widgets/report_empty_state.dart)

## Responsibilities

- define report metadata and entry points
- load report filters/defaults
- load rows/columns from server
- render shared report UI
- keep retry and empty states consistent

## Maintenance Rules

- fix table overflow issues in shared widgets first
- reuse shared filter and empty state widgets
- keep report-specific customizations minimal and local to the page
- send load failures through shared feedback + retry patterns
