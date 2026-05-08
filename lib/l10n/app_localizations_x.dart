import '../app/theme/theme_customization.dart';
import '../app/navigation/app_navigation_config.dart';
import '../core/error/failure.dart';
import '../core/error/frappe_error_message.dart';
import '../core/printing/thermal_printer_config.dart';
import '../features/reports/domain/entities/app_report_definition.dart';
import 'app_localizations.dart';

extension AppLocalizationsX on AppLocalizations {
  String navigationLabelForRoute(String routePath, {required String fallback}) {
    switch (routePath) {
      case AppNavigationConfig.itemsRoute:
        return itemLabel;
      case AppNavigationConfig.itemGroupsRoute:
        return itemGroupLabel;
      case AppNavigationConfig.brandsRoute:
        return brandLabel;
      case AppNavigationConfig.batchesRoute:
        return batchesTitle;
      case AppNavigationConfig.warehousesRoute:
        return warehouseLabel;
      case AppNavigationConfig.territoriesRoute:
        return territoryLabel;
      case AppNavigationConfig.profileRoute:
        return profileLabel;
      case AppNavigationConfig.suppliersRoute:
        return supplierLabel;
      case AppNavigationConfig.purchaseInvoicesRoute:
        return buyingLabel;
      case AppNavigationConfig.popRoute:
        return purchaseLabel;
      case AppNavigationConfig.modeOfPaymentsRoute:
        return modeOfPaymentLabel;
      case AppNavigationConfig.posRoute:
        return salesLabel;
      case AppNavigationConfig.customersRoute:
        return customerLabel;
      case AppNavigationConfig.salesInvoicesRoute:
        return sellingLabel;
      case AppNavigationConfig.itemPricesRoute:
        return itemPriceLabel;
      case AppNavigationConfig.stockBalancesRoute:
        return stockBalanceLabel;
      case AppNavigationConfig.stockTakingRoute:
        return stockTakingTitle;
      case AppNavigationConfig.expenseTypesRoute:
        return expenseTypeLabel;
      case AppNavigationConfig.expenseEntriesRoute:
      case AppNavigationConfig.expensesRoute:
        return expenseLabel;
      case AppNavigationConfig.saleOrdersRoute:
        return saleOrderTitle;
      case AppNavigationConfig.printerSetupRoute:
        return printerSetupTitle;
      case AppNavigationConfig.standaloneReceiptRoute:
        return receiptFormTitle;
      case AppNavigationConfig.themeStudioRoute:
        return themeLabel;
      case AppNavigationConfig.reportsRoute:
        return reportsLabel;
      case AppNavigationConfig.availableBatchReportRoute:
        return batchWiseStockBalanceReportLabel;
      case AppNavigationConfig.bcnPaymentLedgerRoute:
        return paymentLedgerLabel;
      case AppNavigationConfig.bcnSalesAnalysisByQtyRoute:
        return itemWiseSalesAnalysisLabel;
      case AppNavigationConfig.bcnSalesSummaryByItemRoute:
        return itemWiseSalesSummaryLabel;
      case AppNavigationConfig.bcnSalesSummaryV2Route:
        return salesSummaryLabel;
      case AppNavigationConfig.bcnStockBalanceWithPricesRoute:
        return stockBalanceWithPricesLabel;
      case AppNavigationConfig.bcnSalesTotalByCustomerWithInvoiceRoute:
        return salesTotalByCustomerWithInvoiceLabel;
      default:
        return fallback;
    }
  }

  String reportTitleForDefinition(AppReportDefinition definition) {
    switch (definition.slug) {
      case 'available-batch-report':
        return batchWiseStockBalanceReportLabel;
      case 'bcn-payment-ledger':
        return paymentLedgerLabel;
      case 'bcn-sales-analysis-by-qty':
        return itemWiseSalesAnalysisLabel;
      case 'bcn-sales-summary-by-item':
        return itemWiseSalesSummaryLabel;
      case 'bcn-sales-summary-v2':
        return salesSummaryLabel;
      case 'bcn-stock-balance-with-prices':
        return stockBalanceWithPricesLabel;
      case 'bcn-sales-total-by-customer-with-invoice':
        return salesTotalByCustomerWithInvoiceLabel;
      default:
        return definition.title;
    }
  }

  String reportDescriptionForDefinition(AppReportDefinition definition) {
    switch (definition.slug) {
      case 'available-batch-report':
        return reportDescriptionAvailableBatch;
      case 'bcn-payment-ledger':
        return reportDescriptionPaymentLedger;
      case 'bcn-sales-analysis-by-qty':
        return reportDescriptionSalesAnalysisByQty;
      case 'bcn-sales-summary-by-item':
        return reportDescriptionSalesSummaryByItem;
      case 'bcn-sales-summary-v2':
        return reportDescriptionSalesSummaryV2;
      case 'bcn-stock-balance-with-prices':
        return reportDescriptionStockBalanceWithPrices;
      case 'bcn-sales-total-by-customer-with-invoice':
        return reportDescriptionSalesTotalByCustomerWithInvoice;
      default:
        return definition.description;
    }
  }

  String localizedThemeColorSectionLabel(ThemeColorSection section) {
    return switch (section) {
      ThemeColorSection.primary => themeSectionPrimaryLabel,
      ThemeColorSection.background => themeSectionBackgroundLabel,
      ThemeColorSection.surface => themeSectionSurfaceLabel,
      ThemeColorSection.border => themeSectionBorderLabel,
      ThemeColorSection.mutedText => themeSectionMutedTextLabel,
      ThemeColorSection.active => themeSectionActiveLabel,
      ThemeColorSection.inputFill => themeSectionInputFillLabel,
      ThemeColorSection.success => themeSectionSuccessLabel,
      ThemeColorSection.warning => themeSectionWarningLabel,
      ThemeColorSection.error => themeSectionErrorLabel,
      ThemeColorSection.tableHeader => themeSectionTableHeaderLabel,
      ThemeColorSection.inactive => themeSectionInactiveLabel,
      ThemeColorSection.iconAccent => themeSectionIconAccentLabel,
      ThemeColorSection.overlay => themeSectionOverlayLabel,
      ThemeColorSection.navigation => themeSectionNavigationLabel,
      ThemeColorSection.button => themeSectionButtonLabel,
    };
  }

  String localizedReportFilterLabel({
    required String fieldname,
    required String fallback,
  }) {
    switch (fieldname.trim().toLowerCase()) {
      case 'company':
        return companyLabel;
      case 'warehouse':
        return warehouseLabel;
      case 'item_group':
        return itemGroupLabel;
      case 'date':
        return dateLabel;
      case 'from_date':
        return fromDateLabel;
      case 'to_date':
        return toDateLabel;
      case 'mode_of_payment':
        return modeOfPaymentLabel;
      case 'account':
        return accountLabel;
      case 'paid_from':
        return paidFromLabel;
      case 'paid_to':
        return paidToLabel;
      case 'payment_type':
        return paymentTypeLabel;
      case 'views':
      case 'view':
      case 'options':
        return viewsLabel;
      default:
        return fallback;
    }
  }

  String localizedReportFilterLabelFromText(String text) {
    final String fallback = text.trim();
    switch (fallback.toLowerCase()) {
      case 'company':
        return companyLabel;
      case 'warehouse':
        return warehouseLabel;
      case 'item group':
        return itemGroupLabel;
      case 'from date':
        return fromDateLabel;
      case 'to date':
        return toDateLabel;
      case 'mode of payment':
        return modeOfPaymentLabel;
      case 'account':
        return accountLabel;
      case 'views':
      case 'view':
      case 'options':
        return viewsLabel;
      default:
        return fallback;
    }
  }

  String localizedReportColumnLabel({
    required String fieldname,
    required String fallback,
  }) {
    final String normalizedFieldname = fieldname.trim().toLowerCase();
    switch (normalizedFieldname) {
      case 'item':
        return itemLabel;
      case 'item_code':
        return itemCodeLabel;
      case 'item_name':
        return itemNameLabel;
      case 'item_group':
        return itemGroupLabel;
      case 'brand':
        return brandLabel;
      case 'warehouse':
        return warehouseLabel;
      case 'warehouse_type':
        return warehouseTypeLabel;
      case 'batch_no':
        return batchNoLabel;
      case 'actual_qty':
        return actualQtyLabel;
      case 'qty':
        return qtyLabel;
      case 'total_qty':
        return totalQtyLabel;
      case 'valuation_rate':
        return valuationRateLabel;
      case 'amount':
        return amountLabel;
      case 'account':
        return accountLabel;
      case 'posting_date':
        return postingDateLabel;
      case 'voucher_type':
        return voucherTypeLabel;
      case 'voucher_no':
        return voucherNoLabel;
      case 'debit':
        return debitLabel;
      case 'credit':
        return creditLabel;
      case 'balance':
        return balanceLabel;
      case 'against_account':
      case 'against_acc':
        return againstAccountLabel;
      case 'cost_center':
        return costCenterLabel;
      case 'description':
        return descriptionLabel;
      case 'customer_name':
        return customerNameLabel;
      case 'customer_group':
        return customerGroupLabel;
      case 'territory':
        return territoryLabel;
      default:
        return localizedReportColumnLabelFromText(fallback);
    }
  }

  String localizedReportColumnLabelFromText(String text) {
    final String fallback = text.trim();
    final String normalized = fallback
        .toLowerCase()
        .replaceAll('...', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final RegExpMatch? columnMatch = RegExp(
      r'^column\s+(\d+)$',
      caseSensitive: false,
    ).firstMatch(fallback);
    if (columnMatch != null) {
      final int? number = int.tryParse(columnMatch.group(1) ?? '');
      if (number != null) {
        return columnNumberLabel(number);
      }
    }

    switch (normalized) {
      case 'item':
        return itemLabel;
      case 'item code':
        return itemCodeLabel;
      case 'item name':
        return itemNameLabel;
      case 'item group':
        return itemGroupLabel;
      case 'brand':
        return brandLabel;
      case 'warehouse':
        return warehouseLabel;
      case 'warehouse type':
        return warehouseTypeLabel;
      case 'batch no':
        return batchNoLabel;
      case 'actual qty':
        return actualQtyLabel;
      case 'qty':
        return qtyLabel;
      case 'total qty':
        return totalQtyLabel;
      case 'valuation rate':
        return valuationRateLabel;
      case 'amount':
        return amountLabel;
      case 'account':
        return accountLabel;
      case 'posting date':
        return postingDateLabel;
      case 'voucher type':
        return voucherTypeLabel;
      case 'voucher no':
        return voucherNoLabel;
      case 'debit':
        return debitLabel;
      case 'credit':
        return creditLabel;
      case 'balance':
        return balanceLabel;
      case 'against account':
      case 'against acc':
        return againstAccountLabel;
      case 'cost center':
        return costCenterLabel;
      case 'description':
        return descriptionLabel;
      case 'customer name':
        return customerNameLabel;
      case 'customer group':
        return customerGroupLabel;
      case 'territory':
        return territoryLabel;
      case 'total':
        return totalLabel;
      default:
        return fallback;
    }
  }

  String localizedReportStatusMessage(String message) {
    final String sanitized = message
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .trim();
    if (sanitized.isEmpty) {
      return noDataFoundLabel;
    }
    final String normalized = sanitized.toLowerCase();
    if (normalized == 'no data found' || normalized == 'no data found.') {
      return noDataFoundLabel;
    }
    final RegExpMatch? pleaseSelectMatch = RegExp(
      r'^please select (.+?)[.]?$',
      caseSensitive: false,
    ).firstMatch(sanitized);
    if (pleaseSelectMatch != null) {
      final String rawLabel = pleaseSelectMatch.group(1) ?? '';
      final String localizedLabel = localizedReportFilterLabelFromText(
        rawLabel,
      );
      return pleaseSelect(localizedLabel);
    }
    return sanitized;
  }

  String searchInLabel(String target) => searchIn(target);

  String localizedPrinterPaperSizeProfileTitle(
    ThermalPrinterPaperSize paperSize,
  ) {
    return switch (paperSize) {
      ThermalPrinterPaperSize.mm58 => printerPaperSize58ProfileTitle,
      ThermalPrinterPaperSize.mm80 => printerPaperSize80ProfileTitle,
    };
  }

  String localizedPrinterPaperSizeProfileBadge(
    ThermalPrinterPaperSize paperSize,
  ) {
    return switch (paperSize) {
      ThermalPrinterPaperSize.mm58 => printerPaperSize58ProfileBadge,
      ThermalPrinterPaperSize.mm80 => printerPaperSize80ProfileBadge,
    };
  }

  String localizedPrinterSetupMessage(String message) {
    final String sanitized = message.trim();
    if (sanitized.isEmpty) {
      return sanitized;
    }

    final String? exactMatch = switch (sanitized) {
      'Bluetooth receipt printing is not supported on this device.' =>
        bluetoothReceiptPrintingNotSupportedMessage,
      'Bluetooth permission is required to print receipts.' =>
        bluetoothPermissionRequiredToPrintReceiptsMessage,
      'Location permission is required to scan nearby Bluetooth printers.' =>
        locationPermissionRequiredToScanBluetoothPrintersMessage,
      'Bluetooth is off. Please enable it and try again.' =>
        bluetoothIsOffEnableAndTryAgainMessage,
      'USB receipt printing is not supported on this device.' =>
        usbReceiptPrintingNotSupportedMessage,
      'Unable to prepare the receipt.' => unableToPrepareReceiptMessage,
      'Unable to prepare the USB receipt.' =>
        unableToPrepareUsbReceiptMessage,
      'Receipt was not sent to the printer.' =>
        receiptWasNotSentToPrinterMessage,
      'Unable to print the receipt.' => unableToPrintReceiptMessage,
      'Unable to print the USB receipt.' => unableToPrintUsbReceiptMessage,
      _ => null,
    };
    if (exactMatch != null) {
      return exactMatch;
    }

    final RegExpMatch? connectMatch = RegExp(
      r'^Unable to connect to (.+)[.]$',
      caseSensitive: false,
    ).firstMatch(sanitized);
    if (connectMatch != null) {
      return unableToConnectToPrinterMessage(connectMatch.group(1) ?? '');
    }

    final RegExpMatch? usbAccessMatch = RegExp(
      r'^Allow USB access for (.+), then tap Print again[.]$',
      caseSensitive: false,
    ).firstMatch(sanitized);
    if (usbAccessMatch != null) {
      return allowUsbAccessForPrinterThenTapPrintAgainMessage(
        usbAccessMatch.group(1) ?? '',
      );
    }

    return sanitized;
  }

  Failure localizedSalesInvoiceFailure(Failure failure) {
    final String message = failure.message.trim();
    final String? localizedMessage = switch (message) {
      'Sales Invoice is required.' => salesInvoiceRequiredMessage,
      'Payment date is required.' => paymentDateRequiredMessage,
      'Mode of Payment is required.' => modeOfPaymentRequiredMessage,
      'Cash/Bank Account is required.' => cashBankAccountRequiredMessage,
      'Paid amount must be greater than zero.' =>
        paidAmountMustBeGreaterThanZeroMessage,
      'ERPNext created Payment Entry without returning a document name.' =>
        paymentEntryMissingDocumentNameMessage,
      'ERPNext created the Payment Entry but it did not reach Submitted status.' =>
        paymentEntryDidNotReachSubmittedMessage,
      'ERPNext could not record payment for this Sales Invoice. Please review the payment method, cash/bank account, and receivable setup.' =>
        salesInvoicePaymentFallbackFailureMessage,
      'ERPNext rejected Sales Invoice. Please check currency, item price/rate, POS payment details, receivable account, and tax/company setup.' =>
        salesInvoiceRejectedByErpnextMessage,
      'ERPNext could not submit this Sales Invoice. Please review stock, payments, receivable account, and tax/company setup.' =>
        salesInvoiceSubmitFailedMessage,
      'ERPNext could not cancel this Sales Invoice. It may be linked to stock, payments, or accounting entries.' =>
        salesInvoiceCancelFailedMessage,
      'ERPNext could not delete this Sales Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.' =>
        salesInvoiceDeleteFailedMessage,
      'Sales Invoice is missing a receivable account. Please review the receivable account setup.' =>
        salesInvoiceMissingReceivableAccountMessage,
      _ => null,
    };
    return localizedMessage == null
        ? failure
        : copyFailureWithMessage(failure, localizedMessage);
  }

  Failure localizedPurchaseInvoiceFailure(Failure failure) {
    final String message = failure.message.trim();
    final String? localizedMessage = switch (message) {
      'Purchase Invoice is required.' => purchaseInvoiceRequiredMessage,
      'Payment date is required.' => paymentDateRequiredMessage,
      'Mode of Payment is required.' => modeOfPaymentRequiredMessage,
      'Cash/Bank Account is required.' => cashBankAccountRequiredMessage,
      'Paid amount must be greater than zero.' =>
        paidAmountMustBeGreaterThanZeroMessage,
      'ERPNext created Payment Entry without returning a document name.' =>
        paymentEntryMissingDocumentNameMessage,
      'ERPNext created the Payment Entry but it did not reach Submitted status.' =>
        paymentEntryDidNotReachSubmittedMessage,
      'ERPNext could not record payment for this Purchase Invoice. Please review the payment method, cash/bank account, and payable setup.' =>
        purchaseInvoicePaymentFallbackFailureMessage,
      'ERPNext rejected Purchase Invoice. Please check supplier, company defaults, payable account, warehouse, currency, and item lines.' =>
        purchaseInvoiceRejectedByErpnextMessage,
      'ERPNext could not submit this Purchase Invoice. Please review supplier, warehouse, stock receipt dependencies, and payable account setup.' =>
        purchaseInvoiceSubmitFailedMessage,
      'ERPNext could not cancel this Purchase Invoice. It may be linked to stock, payments, or accounting entries.' =>
        purchaseInvoiceCancelFailedMessage,
      'ERPNext could not delete this Purchase Invoice. Only draft or cancelled invoices can be deleted, and linked records must be removed first.' =>
        purchaseInvoiceDeleteFailedMessage,
      'Purchase Invoice is missing a payable account. Please review the payable account setup.' =>
        purchaseInvoiceMissingPayableAccountMessage,
      'ERPNext Buying Settings require a Purchase Order before Purchase Invoice creation.' =>
        purchaseInvoiceBuyingSettingsRequirePurchaseOrderMessage,
      'ERPNext Buying Settings require a Purchase Receipt before Purchase Invoice creation.' =>
        purchaseInvoiceBuyingSettingsRequirePurchaseReceiptMessage,
      _ => null,
    };
    return localizedMessage == null
        ? failure
        : copyFailureWithMessage(failure, localizedMessage);
  }

  String localizedStandaloneReceiptMessage(String message) {
    final String sanitized = message.trim();
    if (sanitized.isEmpty) {
      return sanitized;
    }

    return switch (sanitized) {
      'Open Printer Setup and choose a USB printer before printing.' =>
        openPrinterSetupChooseUsbBeforePrintingMessage,
      'Open Printer Setup and choose a Bluetooth printer before printing.' =>
        openPrinterSetupChooseBluetoothBeforePrintingMessage,
      _ => _localizedStandaloneReceiptPatternMessage(sanitized),
    };
  }

  String _localizedStandaloneReceiptPatternMessage(String message) {
    final RegExpMatch? sentMatch = RegExp(
      r'^Receipt sent to (.+)[.]$',
      caseSensitive: false,
    ).firstMatch(message);
    if (sentMatch != null) {
      return standaloneReceiptSentToPrinterMessage(sentMatch.group(1) ?? '');
    }

    final RegExpMatch? unconfiguredMatch = RegExp(
      r'^(Bluetooth|USB) printer is not configured yet[.]$',
      caseSensitive: false,
    ).firstMatch(message);
    if (unconfiguredMatch != null) {
      return standaloneReceiptPrinterNotConfiguredMessage(
        _localizedPrinterInterfaceLabel(unconfiguredMatch.group(1) ?? ''),
      );
    }

    final RegExpMatch? configuredMatch = RegExp(
      r'^(Bluetooth|USB) printer: (.+) \((.+)\)$',
      caseSensitive: false,
    ).firstMatch(message);
    if (configuredMatch != null) {
      return standaloneReceiptPrinterSummaryMessage(
        _localizedPrinterInterfaceLabel(configuredMatch.group(1) ?? ''),
        configuredMatch.group(2) ?? '',
        configuredMatch.group(3) ?? '',
      );
    }

    return localizedPrinterSetupMessage(message);
  }

  String _localizedPrinterInterfaceLabel(String rawValue) {
    return switch (rawValue.trim().toLowerCase()) {
      'bluetooth' => bluetoothLabel,
      'usb' => usbLabel,
      _ => rawValue,
    };
  }
}
