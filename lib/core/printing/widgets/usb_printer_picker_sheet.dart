import 'package:flutter/material.dart';

import '../thermal_printer_config.dart';
import '../usb_printer_config.dart';
import '../usb_printer_device.dart';

Future<UsbPrinterConfig?> showUsbPrinterPickerSheet(
  BuildContext context, {
  required List<UsbPrinterDevice> printers,
  UsbPrinterConfig? savedPrinter,
}) {
  return showModalBottomSheet<UsbPrinterConfig>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) {
      ThermalPrinterPaperSize selectedPaperSize =
          savedPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      return StatefulBuilder(
        builder: (
          BuildContext context,
          void Function(void Function()) setModalState,
        ) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Choose USB Printer',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select a connected USB printer and paper width for receipts.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: ThermalPrinterPaperSize.values
                        .map(
                          (ThermalPrinterPaperSize paperSize) => ChoiceChip(
                            label: Text(paperSize.label),
                            selected: selectedPaperSize == paperSize,
                            onSelected: (bool selected) {
                              if (!selected) {
                                return;
                              }
                              setModalState(() {
                                selectedPaperSize = paperSize;
                              });
                            },
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 320,
                    child: printers.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No USB printers were found. Connect the printer and try again.',
                            ),
                          )
                        : ListView.separated(
                            itemCount: printers.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (BuildContext context, int index) {
                              final UsbPrinterDevice printer = printers[index];
                              final bool isSaved =
                                  savedPrinter != null &&
                                  printer.vendorId == savedPrinter.vendorId &&
                                  printer.productId ==
                                      savedPrinter.productId &&
                                  printer.address == savedPrinter.address;
                              final String subtitle =
                                  'VID ${printer.vendorId.isEmpty ? '-' : printer.vendorId} | '
                                  'PID ${printer.productId.isEmpty ? '-' : printer.productId}'
                                  '${printer.address.trim().isEmpty ? '' : '\n${printer.address.trim()}'}';
                              return ListTile(
                                leading: const Icon(Icons.usb_rounded),
                                title: Text(printer.displayName),
                                subtitle: Text(subtitle),
                                isThreeLine: printer.address.trim().isNotEmpty,
                                trailing: isSaved
                                    ? const Icon(
                                        Icons.check_circle_outline_rounded,
                                      )
                                    : const Icon(Icons.usb_rounded),
                                onTap: () => Navigator.of(context).pop(
                                  printer.toConfig(
                                    paperSize: selectedPaperSize,
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
