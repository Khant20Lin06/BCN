import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/printing/printer_interface.dart';
import '../../../../core/printing/sales_invoice_pdf_service.dart';
import '../../../../core/printing/thermal_printer_config.dart';
import '../../../../core/printing/thermal_printer_device.dart';
import '../../../../core/printing/thermal_receipt_service.dart';
import '../../../../core/printing/usb_printer_config.dart';
import '../../../../core/printing/usb_printer_device.dart';
import '../../../../core/printing/usb_receipt_service.dart';
import '../../../../core/printing/widgets/server_print_format_picker_sheet.dart';
import '../../../../core/printing/widgets/thermal_printer_picker_sheet.dart';
import '../../../../core/printing/widgets/usb_printer_picker_sheet.dart';
import '../../../../core/storage/secure_storage_service.dart';

class PrinterSetupPage extends ConsumerStatefulWidget {
  const PrinterSetupPage({super.key});

  @override
  ConsumerState<PrinterSetupPage> createState() => _PrinterSetupPageState();
}

class _PrinterSetupPageState extends ConsumerState<PrinterSetupPage> {
  PrinterInterface _selectedInterface = PrinterInterface.bluetooth;
  ThermalPrinterConfig? _thermalPrinter;
  UsbPrinterConfig? _usbPrinter;
  ThermalPrinterPaperSize _thermalPaperSize = ThermalPrinterPaperSize.mm58;
  ThermalPrinterPaperSize _usbPaperSize = ThermalPrinterPaperSize.mm58;
  String? _thermalFormat;
  String? _usbFormat;
  bool _useEscPosImageFallback = true;
  List<ServerPrintFormatOption> _printFormats = const <ServerPrintFormatOption>[
    ServerPrintFormatOption.standard(),
  ];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _didRunInitialPermissionPreflight = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadState();
    });
  }

  Future<void> _loadState() async {
    final SecureStorageService storage = ref.read(secureStorageServiceProvider);
    final ThermalReceiptService thermalService = ref.read(
      thermalReceiptServiceProvider,
    );
    final UsbReceiptService usbService = ref.read(usbReceiptServiceProvider);
    final SalesInvoicePdfService pdfService = ref.read(
      salesInvoicePdfServiceProvider,
    );

    final PrinterInterface? savedInterface = await storage
        .getPreferredPrinterInterface();
    final ThermalPrinterConfig? savedThermalPrinter = await thermalService
        .getSavedPrinter();
    final UsbPrinterConfig? savedUsbPrinter = await usbService
        .getSavedPrinter();
    final String? savedThermalFormat = await thermalService
        .getPreferredPrintFormat();
    final String? savedUsbFormat = await usbService.getPreferredPrintFormat();
    final bool savedEscPosImageFallback =
        await storage.getPreferredEscPosImageFallbackEnabled() ?? true;
    final List<ServerPrintFormatOption> formats = await pdfService
        .fetchServerPrintFormats();

    if (!mounted) {
      return;
    }

    setState(() {
      _selectedInterface =
          savedInterface ??
          (savedUsbPrinter != null
              ? PrinterInterface.usb
              : PrinterInterface.bluetooth);
      _thermalPrinter = savedThermalPrinter;
      _usbPrinter = savedUsbPrinter;
      _thermalPaperSize =
          savedThermalPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      _usbPaperSize =
          savedUsbPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      _thermalFormat = savedThermalFormat;
      _usbFormat = savedUsbFormat;
      _useEscPosImageFallback = savedEscPosImageFallback;
      _printFormats = formats;
      _isLoading = false;
    });

    _triggerPermissionPreflight(
      initialLoad: true,
      savedUsbPrinter: savedUsbPrinter,
    );
  }

  void _triggerPermissionPreflight({
    bool initialLoad = false,
    UsbPrinterConfig? savedUsbPrinter,
  }) {
    if (initialLoad && _didRunInitialPermissionPreflight) {
      return;
    }
    if (initialLoad) {
      _didRunInitialPermissionPreflight = true;
    }
    unawaited(_runPermissionPreflight(savedUsbPrinter: savedUsbPrinter));
  }

  Future<void> _runPermissionPreflight({
    UsbPrinterConfig? savedUsbPrinter,
  }) async {
    if (!mounted) {
      return;
    }

    if (_selectedInterface == PrinterInterface.bluetooth) {
      final ThermalReceiptService thermalService = ref.read(
        thermalReceiptServiceProvider,
      );
      await thermalService.ensureBluetoothReady(forDiscovery: true);
      return;
    }

    final UsbPrinterConfig? targetPrinter = savedUsbPrinter ?? _usbPrinter;
    if (targetPrinter == null) {
      return;
    }

    final UsbReceiptService usbService = ref.read(usbReceiptServiceProvider);
    await usbService.warmConnection(printer: targetPrinter);
  }

  ThermalPrinterPaperSize get _selectedPaperSize =>
      _selectedInterface == PrinterInterface.bluetooth
      ? _thermalPaperSize
      : _usbPaperSize;

  String? get _selectedFormatValue =>
      _selectedInterface == PrinterInterface.bluetooth
      ? _thermalFormat
      : _usbFormat;

  String get _selectedFormatLabel {
    final String? selectedValue = _selectedFormatValue;
    if (selectedValue == null || selectedValue.trim().isEmpty) {
      return 'Standard';
    }
    for (final ServerPrintFormatOption format in _printFormats) {
      if ((format.serverValue ?? '') == selectedValue) {
        return format.label;
      }
    }
    return selectedValue;
  }

  String get _selectedPrinterLabel {
    if (_selectedInterface == PrinterInterface.bluetooth) {
      final ThermalPrinterConfig? printer = _thermalPrinter;
      if (printer == null) {
        return 'No Bluetooth printer selected';
      }
      return printer.displayName;
    }

    final UsbPrinterConfig? printer = _usbPrinter;
    if (printer == null) {
      return 'No USB printer selected';
    }
    return printer.displayName;
  }

  void _setSelectedPaperSize(ThermalPrinterPaperSize paperSize) {
    setState(() {
      if (_selectedInterface == PrinterInterface.bluetooth) {
        _thermalPaperSize = paperSize;
        final ThermalPrinterConfig? printer = _thermalPrinter;
        if (printer != null) {
          _thermalPrinter = ThermalPrinterConfig(
            name: printer.name,
            macAddress: printer.macAddress,
            paperSize: paperSize,
          );
        }
      } else {
        _usbPaperSize = paperSize;
        final UsbPrinterConfig? printer = _usbPrinter;
        if (printer != null) {
          _usbPrinter = UsbPrinterConfig(
            name: printer.name,
            vendorId: printer.vendorId,
            productId: printer.productId,
            address: printer.address,
            paperSize: paperSize,
          );
        }
      }
    });
  }

  Future<ThermalPrinterPickerRefreshResult> _loadThermalPrinterPickerState({
    ThermalPrinterConfig? savedPrinter,
  }) async {
    final ThermalReceiptService thermalService = ref.read(
      thermalReceiptServiceProvider,
    );
    final String? readyError = await thermalService.ensureBluetoothReady(
      forDiscovery: true,
    );
    if (readyError != null) {
      return ThermalPrinterPickerRefreshResult(
        printers: _mergeThermalPrinters(
          const <ThermalPrinterDevice>[],
          savedPrinter: savedPrinter,
        ),
        helperMessage: readyError,
      );
    }

    try {
      final List<ThermalPrinterDevice> discoveredPrinters = await thermalService
          .discoverNearbyPrinters();
      final List<ThermalPrinterDevice> mergedPrinters = _mergeThermalPrinters(
        discoveredPrinters,
        savedPrinter: savedPrinter,
      );
      return ThermalPrinterPickerRefreshResult(
        printers: mergedPrinters,
        helperMessage: mergedPrinters.isEmpty
            ? 'No nearby Bluetooth printers were found. Make sure the printer is on and Bluetooth is enabled.'
            : null,
      );
    } catch (_) {
      final List<ThermalPrinterConfig> pairedPrinters = await thermalService
          .getPairedPrinters();
      return ThermalPrinterPickerRefreshResult(
        printers: _mergeThermalPrinters(
          pairedPrinters
              .map(
                (ThermalPrinterConfig printer) => ThermalPrinterDevice(
                  name: printer.name,
                  macAddress: printer.macAddress,
                  isPaired: true,
                ),
              )
              .toList(growable: false),
          savedPrinter: savedPrinter,
        ),
        helperMessage:
            'Nearby scan did not finish. Showing paired printers only.',
      );
    }
  }

  List<ThermalPrinterDevice> _mergeThermalPrinters(
    List<ThermalPrinterDevice> printers, {
    ThermalPrinterConfig? savedPrinter,
  }) {
    final Map<String, ThermalPrinterDevice> merged =
        <String, ThermalPrinterDevice>{};

    if (savedPrinter != null && savedPrinter.macAddress.trim().isNotEmpty) {
      merged[savedPrinter.macAddress] = ThermalPrinterDevice(
        name: savedPrinter.name,
        macAddress: savedPrinter.macAddress,
        isPaired: true,
      );
    }

    for (final ThermalPrinterDevice printer in printers) {
      if (printer.macAddress.trim().isEmpty) {
        continue;
      }
      merged[printer.macAddress] = printer;
    }

    final List<ThermalPrinterDevice>
    ordered = merged.values.toList(growable: false)
      ..sort((ThermalPrinterDevice left, ThermalPrinterDevice right) {
        final bool leftIsSaved =
            savedPrinter != null && left.macAddress == savedPrinter.macAddress;
        final bool rightIsSaved =
            savedPrinter != null && right.macAddress == savedPrinter.macAddress;
        if (leftIsSaved != rightIsSaved) {
          return leftIsSaved ? -1 : 1;
        }
        if (left.isPaired != right.isPaired) {
          return left.isPaired ? -1 : 1;
        }
        return left.displayName.toLowerCase().compareTo(
          right.displayName.toLowerCase(),
        );
      });
    return ordered;
  }

  Future<void> _choosePrinter() async {
    if (_selectedInterface == PrinterInterface.bluetooth) {
      await _chooseBluetoothPrinter();
      return;
    }
    await _chooseUsbPrinter();
  }

  Future<void> _chooseBluetoothPrinter() async {
    final ThermalReceiptService thermalService = ref.read(
      thermalReceiptServiceProvider,
    );
    final ThermalPrinterConfig? selectedPrinter =
        await showThermalPrinterPickerSheet(
          context,
          printers: _mergeThermalPrinters(
            const <ThermalPrinterDevice>[],
            savedPrinter: _thermalPrinter,
          ),
          savedPrinter: _thermalPrinter,
          initialPaperSize: _thermalPaperSize,
          helperMessage: _thermalPrinter == null
              ? 'Searching Bluetooth printers...'
              : 'Saved printer shown below. Refresh to search nearby printers.',
          onPair: (ThermalPrinterDevice printer) =>
              thermalService.pairPrinter(printer.macAddress),
          onRefreshPrinters: () =>
              _loadThermalPrinterPickerState(savedPrinter: _thermalPrinter),
          autoRefresh: true,
        );

    if (!mounted || selectedPrinter == null) {
      return;
    }

    setState(() {
      _thermalPrinter = selectedPrinter;
      _thermalPaperSize = selectedPrinter.paperSize;
    });
  }

  Future<void> _chooseUsbPrinter() async {
    final UsbReceiptService usbService = ref.read(usbReceiptServiceProvider);
    final String? readyError = await usbService.ensureUsbReady();
    if (readyError != null) {
      if (mounted) {
        context.showAppError(readyError);
      }
      return;
    }

    final List<UsbPrinterDevice> printers = await usbService
        .discoverUsbPrinters();
    if (!mounted) {
      return;
    }

    final UsbPrinterConfig? selectedPrinter = await showUsbPrinterPickerSheet(
      context,
      printers: printers,
      savedPrinter: _usbPrinter,
      initialPaperSize: _usbPaperSize,
    );
    if (!mounted || selectedPrinter == null) {
      return;
    }

    setState(() {
      _usbPrinter = selectedPrinter;
      _usbPaperSize = selectedPrinter.paperSize;
    });
  }

  Future<void> _chooseFormat() async {
    final ServerPrintFormatOption? selectedFormat =
        await showServerPrintFormatPickerSheet(
          context,
          printFormats: _printFormats,
          title: 'Choose Default Print Format',
          description:
              'This format will be used when you tap Print from Sales Invoice.',
          selectedServerValue: _selectedFormatValue,
        );
    if (!mounted || selectedFormat == null) {
      return;
    }

    setState(() {
      if (_selectedInterface == PrinterInterface.bluetooth) {
        _thermalFormat = selectedFormat.serverValue;
      } else {
        _usbFormat = selectedFormat.serverValue;
      }
    });
  }

  Future<void> _save() async {
    if (_selectedInterface == PrinterInterface.bluetooth &&
        _thermalPrinter == null) {
      context.showAppError('Choose a Bluetooth printer first.');
      return;
    }
    if (_selectedInterface == PrinterInterface.usb && _usbPrinter == null) {
      context.showAppError('Choose a USB printer first.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final SecureStorageService storage = ref.read(
        secureStorageServiceProvider,
      );
      final ThermalReceiptService thermalService = ref.read(
        thermalReceiptServiceProvider,
      );
      final UsbReceiptService usbService = ref.read(usbReceiptServiceProvider);

      if (_thermalPrinter != null) {
        await thermalService.savePreferredPrinter(_thermalPrinter!);
      }
      await thermalService.savePreferredPrintFormat(_thermalFormat);

      if (_usbPrinter != null) {
        await usbService.savePreferredPrinter(_usbPrinter!);
      }
      await usbService.savePreferredPrintFormat(_usbFormat);

      await storage.savePreferredPrinterInterface(_selectedInterface);
      await storage.savePreferredEscPosImageFallbackEnabled(
        _useEscPosImageFallback,
      );
      if (!mounted) {
        return;
      }
      context.showAppSuccess('Printer setup saved.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ColoredBox(
      color: theme.colorScheme.surfaceContainer,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: <Widget>[
                Builder(
                  builder: (BuildContext drawerContext) {
                    return IconButton(
                      onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                      icon: const Icon(Icons.menu_rounded),
                    );
                  },
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Printer Setup',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(_isSaving ? 'Saving...' : 'Save'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Text(
                  'Choose the printer once here. Sales Invoice print will use this setup directly without asking again.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Paper Size',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: ThermalPrinterPaperSize.values
                              .map(
                                (ThermalPrinterPaperSize paperSize) => Padding(
                                  padding: const EdgeInsets.only(bottom: 0),
                                  child: ChoiceChip(
                                    label: Text(paperSize.label),
                                    selected: _selectedPaperSize == paperSize,
                                    onSelected: (bool selected) {
                                      if (!selected) {
                                        return;
                                      }
                                      _setSelectedPaperSize(paperSize);
                                    },
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Interface',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: PrinterInterface.values
                              .map(
                                (PrinterInterface value) => ChoiceChip(
                                  label: Text(value.label),
                                  selected: _selectedInterface == value,
                                  onSelected: (bool selected) {
                                    if (!selected) {
                                      return;
                                    }
                                    setState(() {
                                      _selectedInterface = value;
                                    });
                                    _triggerPermissionPreflight();
                                  },
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Printer',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _selectedPrinterLabel,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: _choosePrinter,
                            icon: Icon(
                              _selectedInterface == PrinterInterface.bluetooth
                                  ? Icons.bluetooth_searching_rounded
                                  : Icons.usb_rounded,
                            ),
                            label: const Text('Search'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: const Text('Default Print Format'),
                    subtitle: Text(_selectedFormatLabel),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _chooseFormat,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile.adaptive(
                    value: _useEscPosImageFallback,
                    onChanged: (bool value) {
                      setState(() {
                        _useEscPosImageFallback = value;
                      });
                    },
                    title: const Text('Use Myanmar Font'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
