import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

enum SalesInvoicePrintOption {
  printA4Pdf,
  sharePdf,
  thermalReceipt,
  chooseThermalPrinter,
  usbReceipt,
  chooseUsbPrinter,
  wifiReceipt,
  chooseWifiPrinter,
}

Future<SalesInvoicePrintOption?> showSalesInvoicePrintOptionsSheet(
  BuildContext context, {
  required bool hasSavedThermalPrinter,
  required bool hasSavedUsbPrinter,
  bool hasSavedWifiPrinter = false,
}) {
  return showModalBottomSheet<SalesInvoicePrintOption>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) {
      final AppLocalizations l10n = AppLocalizations.of(context)!;
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(l10n.printA4PdfLabel),
                subtitle: Text(l10n.printA4PdfDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.printA4Pdf,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: Text(l10n.sharePdfLabel),
                subtitle: Text(l10n.sharePdfDescription),
                onTap: () =>
                    Navigator.of(context).pop(SalesInvoicePrintOption.sharePdf),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(
                  hasSavedThermalPrinter
                      ? l10n.salesInvoicePrintReceiptSavedPrinterLabel
                      : l10n.salesInvoicePrintReceiptLabel,
                ),
                subtitle: Text(l10n.salesInvoicePrintThermalReceiptDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.thermalReceipt,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.bluetooth_searching_outlined),
                title: Text(l10n.chooseThermalPrinterTitle),
                subtitle: Text(l10n.chooseThermalPrinterDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.chooseThermalPrinter,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.usb_rounded),
                title: Text(
                  hasSavedUsbPrinter
                      ? l10n.salesInvoicePrintUsbReceiptSavedPrinterLabel
                      : l10n.salesInvoicePrintUsbReceiptLabel,
                ),
                subtitle: Text(l10n.salesInvoicePrintUsbReceiptDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.usbReceipt,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.usb_outlined),
                title: Text(l10n.chooseUsbPrinterTitle),
                subtitle: Text(l10n.chooseUsbPrinterDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.chooseUsbPrinter,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.wifi_rounded),
                title: Text(
                  hasSavedWifiPrinter
                      ? l10n.salesInvoicePrintWifiReceiptSavedPrinterLabel
                      : l10n.salesInvoicePrintWifiReceiptLabel,
                ),
                subtitle: Text(l10n.salesInvoicePrintWifiReceiptDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.wifiReceipt,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.wifi_find_rounded),
                title: Text(l10n.chooseWifiPrinterTitle),
                subtitle: Text(l10n.chooseWifiPrinterDescription),
                onTap: () => Navigator.of(context).pop(
                  SalesInvoicePrintOption.chooseWifiPrinter,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
