import 'package:flutter/material.dart';

enum SalesInvoicePrintOption {
  printA4Pdf,
  sharePdf,
  browserPrint,
  thermalReceipt,
  chooseThermalPrinter,
  usbReceipt,
  chooseUsbPrinter,
}

Future<SalesInvoicePrintOption?> showSalesInvoicePrintOptionsSheet(
  BuildContext context, {
  required bool hasSavedThermalPrinter,
  required bool hasSavedUsbPrinter,
}) {
  return showModalBottomSheet<SalesInvoicePrintOption>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) {
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Print A4 / PDF'),
                subtitle: const Text(
                  'Use a server PDF with the system print dialog.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.printA4Pdf),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share PDF'),
                subtitle: const Text(
                  'Share the server PDF with another app.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.sharePdf),
              ),
              ListTile(
                leading: const Icon(Icons.open_in_browser_outlined),
                title: const Text('Preview in App'),
                subtitle: const Text(
                  'Open the Frappe printview page inside the app.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.browserPrint),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(
                  hasSavedThermalPrinter
                      ? 'Print Receipt (Saved Printer)'
                      : 'Print Receipt',
                ),
                subtitle: const Text(
                  'Use the saved Bluetooth printer, then choose a server print format for the receipt.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.thermalReceipt),
              ),
              ListTile(
                leading: const Icon(Icons.bluetooth_searching_outlined),
                title: const Text('Choose Thermal Printer'),
                subtitle: const Text(
                  'Pick or change the Bluetooth receipt printer and paper size.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.chooseThermalPrinter),
              ),
              ListTile(
                leading: const Icon(Icons.usb_rounded),
                title: Text(
                  hasSavedUsbPrinter
                      ? 'Print USB Receipt (Saved Printer)'
                      : 'Print USB Receipt',
                ),
                subtitle: const Text(
                  'Use the saved USB printer, then choose a server print format for the receipt.',
                ),
                onTap: () =>
                    Navigator.of(context).pop(SalesInvoicePrintOption.usbReceipt),
              ),
              ListTile(
                leading: const Icon(Icons.usb_outlined),
                title: const Text('Choose USB Printer'),
                subtitle: const Text(
                  'Pick or change the connected USB printer and paper size.',
                ),
                onTap: () => Navigator.of(
                  context,
                ).pop(SalesInvoicePrintOption.chooseUsbPrinter),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
