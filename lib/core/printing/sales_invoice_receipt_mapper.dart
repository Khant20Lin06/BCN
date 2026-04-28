import '../../features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import '../utils/app_date_format.dart';
import '../utils/number_display.dart';
import 'app_receipt_models.dart';

class SalesInvoiceReceiptMapper {
  const SalesInvoiceReceiptMapper();

  AppReceiptDocument map(
    SalesInvoiceEntity invoice, {
    List<String>? footerLines,
  }) {
    final double itemSubtotal = invoice.items.fold<double>(
      0,
      (double runningTotal, SalesInvoiceLineEntity line) =>
          runningTotal + line.qty * (line.rate ?? 0),
    );

    final List<AppReceiptMetaRow> metadata = <AppReceiptMetaRow>[
      AppReceiptMetaRow(label: 'Invoice', value: invoice.id),
      if (invoice.postingDate != null)
        AppReceiptMetaRow(
          label: 'Date',
          value: AppDateFormat.formatDisplayDate(invoice.postingDate),
        ),
      if (invoice.dueDate != null)
        AppReceiptMetaRow(
          label: 'Due Date',
          value: AppDateFormat.formatDisplayDate(invoice.dueDate),
        ),
      AppReceiptMetaRow(
        label: 'Customer',
        value: _preferredCustomerLabel(invoice),
      ),
      if (invoice.sourceWarehouse.trim().isNotEmpty)
        AppReceiptMetaRow(
          label: 'Warehouse',
          value: invoice.sourceWarehouse.trim(),
        ),
      if (invoice.paymentMode.trim().isNotEmpty)
        AppReceiptMetaRow(label: 'Payment', value: invoice.paymentMode.trim()),
      if (invoice.cashBankAccount.trim().isNotEmpty)
        AppReceiptMetaRow(
          label: 'Cash/Bank',
          value: invoice.cashBankAccount.trim(),
        ),
      AppReceiptMetaRow(
        label: 'Outstanding',
        value: _formatMoney(
          invoice.currency,
          invoice.resolvedOutstandingAmount,
        ),
      ),
      if (invoice.status.trim().isNotEmpty)
        AppReceiptMetaRow(label: 'Status', value: invoice.status.trim()),
    ];

    final List<AppReceiptItemRow> items = invoice.items
        .map((SalesInvoiceLineEntity line) {
          final double lineRate = line.rate ?? 0;
          final String normalizedUom = line.uom.trim();
          final List<String> detailLines = <String>[
            if (line.batchNo.trim().isNotEmpty) 'Batch ${line.batchNo.trim()}',
            if (line.serialNo.trim().isNotEmpty)
              'Serial ${line.serialNo.trim()}',
            if (line.expiryDate != null)
              'Expiry ${AppDateFormat.formatDisplayDate(line.expiryDate)}',
          ];

          return AppReceiptItemRow(
            title: _preferredItemLabel(line),
            subtitle: lineRate > 0
                ? 'Unit ${_formatMoney(invoice.currency, lineRate)}'
                : null,
            quantityLabel: normalizedUom.isEmpty
                ? 'Qty ${NumberDisplay.decimal(line.qty)}'
                : 'Qty ${NumberDisplay.decimal(line.qty)} $normalizedUom',
            amountLabel: _formatMoney(invoice.currency, line.qty * lineRate),
            detailLines: detailLines,
          );
        })
        .toList(growable: false);

    final List<AppReceiptTotalRow> totals = <AppReceiptTotalRow>[
      if (items.isNotEmpty)
        AppReceiptTotalRow(
          label: 'Items Total',
          value: _formatMoney(invoice.currency, itemSubtotal),
        ),
      AppReceiptTotalRow(
        label: 'Grand Total',
        value: _formatMoney(invoice.currency, invoice.grandTotal),
        emphasize: true,
      ),
      if (invoice.paymentAmount != null)
        AppReceiptTotalRow(
          label: 'Paid Amount',
          value: _formatMoney(invoice.currency, invoice.paymentAmount!),
        ),
    ];

    return AppReceiptDocument(
      title: invoice.isPos ? 'POS Receipt' : 'Sales Receipt',
      subtitle: invoice.id,
      metadata: metadata,
      items: items,
      totals: totals,
      footerLines: _resolveFooterLines(footerLines),
    );
  }

  String _formatMoney(String currency, num value) {
    final String normalizedCurrency = currency.trim();
    if (normalizedCurrency.isEmpty) {
      return NumberDisplay.amount(value);
    }
    return '$normalizedCurrency ${NumberDisplay.amount(value)}';
  }

  String _orDash(String value) {
    final String normalized = value.trim();
    return normalized.isEmpty ? '-' : normalized;
  }

  String _preferredItemLabel(SalesInvoiceLineEntity line) {
    final String itemName = line.itemName.trim();
    if (itemName.isNotEmpty) {
      return itemName;
    }
    return _orDash(line.itemCode);
  }

  String _preferredCustomerLabel(SalesInvoiceEntity invoice) {
    final String customerName = invoice.customerName.trim();
    if (customerName.isNotEmpty) {
      return customerName;
    }
    return _orDash(invoice.customer);
  }

  List<String> _resolveFooterLines(List<String>? footerLines) {
    final List<String> normalizedLines = (footerLines ?? const <String>[])
        .map((String line) => line.trim())
        .where((String line) => line.isNotEmpty)
        .toList(growable: false);
    if (normalizedLines.isEmpty) {
      return const <String>['Thank you'];
    }
    return normalizedLines;
  }
}
