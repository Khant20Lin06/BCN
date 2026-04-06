import 'package:flutter/material.dart';

import '../thermal_printer_config.dart';
import '../thermal_printer_device.dart';

class ThermalPrinterPickerRefreshResult {
  const ThermalPrinterPickerRefreshResult({
    required this.printers,
    this.helperMessage,
  });

  final List<ThermalPrinterDevice> printers;
  final String? helperMessage;
}

Future<ThermalPrinterConfig?> showThermalPrinterPickerSheet(
  BuildContext context, {
  required List<ThermalPrinterDevice> printers,
  ThermalPrinterConfig? savedPrinter,
  String? helperMessage,
  Future<bool> Function(ThermalPrinterDevice printer)? onPair,
  Future<ThermalPrinterPickerRefreshResult> Function()? onRefreshPrinters,
  bool autoRefresh = false,
}) {
  return showModalBottomSheet<ThermalPrinterConfig>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext context) {
      ThermalPrinterPaperSize selectedPaperSize =
          savedPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      final List<ThermalPrinterDevice> modalPrinters =
          List<ThermalPrinterDevice>.of(printers);
      String? statusMessage = helperMessage;
      String? pairingAddress;
      bool isLoading = false;
      bool hasStartedRefresh = false;
      return StatefulBuilder(
        builder: (
          BuildContext context,
          void Function(void Function()) setModalState,
        ) {
          Future<void> refreshPrinters() async {
            if (onRefreshPrinters == null || isLoading) {
              return;
            }
            setModalState(() {
              isLoading = true;
              statusMessage = 'Searching Bluetooth printers...';
            });

            try {
              final ThermalPrinterPickerRefreshResult refreshed =
                  await onRefreshPrinters();
              if (!context.mounted) {
                return;
              }
              setModalState(() {
                modalPrinters
                  ..clear()
                  ..addAll(refreshed.printers);
                isLoading = false;
                statusMessage = refreshed.helperMessage;
              });
            } catch (_) {
              if (!context.mounted) {
                return;
              }
              setModalState(() {
                isLoading = false;
                statusMessage = modalPrinters.isEmpty
                    ? 'Unable to search Bluetooth printers right now. Make sure Bluetooth is on and try again.'
                    : 'Unable to refresh Bluetooth printers right now.';
              });
            }
          }

          if (autoRefresh && !hasStartedRefresh && onRefreshPrinters != null) {
            hasStartedRefresh = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              refreshPrinters();
            });
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Choose Bluetooth Printer',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select a nearby or paired printer and paper width for thermal receipts.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (onRefreshPrinters != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: isLoading ? null : refreshPrinters,
                        icon: isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                        label: Text(isLoading ? 'Searching...' : 'Refresh'),
                      ),
                    ),
                  ],
                  if (statusMessage?.trim().isNotEmpty == true) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        statusMessage!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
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
                    child: modalPrinters.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No nearby Bluetooth printers were found. Make sure the printer is on and Bluetooth is enabled.',
                            ),
                          )
                        : ListView.separated(
                            itemCount: modalPrinters.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (BuildContext context, int index) {
                              final ThermalPrinterDevice printer =
                                  modalPrinters[index];
                              final bool isSaved =
                                  savedPrinter != null &&
                                  printer.macAddress == savedPrinter.macAddress;
                              final bool isPairing =
                                  pairingAddress == printer.macAddress;
                              final String stateLabel = printer.isPaired
                                  ? 'Paired'
                                  : 'Tap to pair and select';
                              return ListTile(
                                leading: const Icon(Icons.print_outlined),
                                title: Text(printer.displayName),
                                subtitle: Text(
                                  '${printer.macAddress}\n$stateLabel',
                                ),
                                isThreeLine: true,
                                trailing: isSaved
                                    ? const Icon(
                                        Icons.check_circle_outline_rounded,
                                      )
                                    : isPairing
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : printer.isPaired
                                    ? const Icon(
                                        Icons.bluetooth_connected_outlined,
                                      )
                                    : const Icon(
                                        Icons.bluetooth_searching_outlined,
                                      ),
                                onTap: () async {
                                  if (printer.isPaired || onPair == null) {
                                    Navigator.of(context).pop(
                                      printer.toConfig(
                                        paperSize: selectedPaperSize,
                                      ),
                                    );
                                    return;
                                  }

                                  setModalState(() {
                                    pairingAddress = printer.macAddress;
                                    statusMessage =
                                        'Pairing ${printer.displayName}...';
                                  });

                                  final bool paired = await onPair(printer);
                                  if (!context.mounted) {
                                    return;
                                  }

                                  if (!paired) {
                                    setModalState(() {
                                      pairingAddress = null;
                                      statusMessage =
                                          'Unable to pair ${printer.displayName}. Make sure the printer is in pairing mode and try again.';
                                    });
                                    return;
                                  }

                                  Navigator.of(context).pop(
                                    printer.copyWith(isPaired: true).toConfig(
                                      paperSize: selectedPaperSize,
                                    ),
                                  );
                                },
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
