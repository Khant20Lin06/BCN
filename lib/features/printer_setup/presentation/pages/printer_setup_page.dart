import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' show openAppSettings;

import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/printing/printer_interface.dart';
import '../../../../core/printing/sales_invoice_pdf_service.dart';
import '../../../../core/printing/thermal_printer_config.dart';
import '../../../../core/printing/thermal_printer_device.dart';
import '../../../../core/printing/thermal_receipt_service.dart';
import '../../../../core/printing/usb_printer_config.dart';
import '../../../../core/printing/usb_printer_device.dart';
import '../../../../core/printing/usb_receipt_service.dart';
import '../../../../core/printing/wifi_printer_config.dart';
import '../../../../core/printing/wifi_receipt_service.dart';
import '../../../../core/printing/widgets/server_print_format_picker_sheet.dart';
import '../../../../core/printing/widgets/thermal_printer_picker_sheet.dart';
import '../../../../core/printing/widgets/usb_printer_picker_sheet.dart';
import '../../../../core/printing/widgets/wifi_printer_picker_sheet.dart';
import '../../../../core/settings/system_settings_remote_ds.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/widgets/hover_clear_suffix.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../../standalone_receipt/presentation/controllers/standalone_receipt_visibility_provider.dart';

class PrinterSetupPage extends ConsumerStatefulWidget {
  const PrinterSetupPage({super.key});

  @override
  ConsumerState<PrinterSetupPage> createState() => _PrinterSetupPageState();
}

enum _BtPermState { unknown, checking, granted, denied, permanentlyDenied }

class _PrinterSetupPageState extends ConsumerState<PrinterSetupPage> {
  PrinterInterface _selectedInterface = PrinterInterface.bluetooth;
  ThermalPrinterConfig? _thermalPrinter;
  UsbPrinterConfig? _usbPrinter;
  WifiPrinterConfig? _wifiPrinter;
  ThermalPrinterPaperSize _thermalPaperSize = ThermalPrinterPaperSize.mm58;
  ThermalPrinterPaperSize _usbPaperSize = ThermalPrinterPaperSize.mm58;
  ThermalPrinterPaperSize _wifiPaperSize = ThermalPrinterPaperSize.mm80;
  String? _thermalFormat;
  String? _usbFormat;
  String? _wifiFormat;
  bool _useEscPosImageFallback = true;
  double _myanmarFontScale = 1.0;
  double _latinFontScale = 1.0;
  bool _showStandaloneReceiptForm = false;
  final TextEditingController _receiptFooterController =
      TextEditingController();
  List<ServerPrintFormatOption> _printFormats = const <ServerPrintFormatOption>[
    ServerPrintFormatOption.standard(),
  ];
  bool _isLoading = true;
  bool _isSaving = false;

  _BtPermState _btPerm = _BtPermState.unknown;
  bool _btPermRequesting = false;

  bool _initialized = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadState();
      });
    }
  }

  @override
  void dispose() {
    _receiptFooterController.dispose();
    super.dispose();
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
    final SystemSettingsRemoteDataSource systemSettings =
        SystemSettingsRemoteDataSource(
          ref.read(salesInvoicesApiClientProvider),
        );

    final WifiReceiptService wifiService = ref.read(wifiReceiptServiceProvider);

    final PrinterInterface? savedInterface = await storage
        .getPreferredPrinterInterface();
    final ThermalPrinterConfig? savedThermalPrinter = await thermalService
        .getSavedPrinter();
    final UsbPrinterConfig? savedUsbPrinter = await usbService
        .getSavedPrinter();
    final WifiPrinterConfig? savedWifiPrinter = await wifiService
        .getSavedPrinter();
    final String? savedThermalFormat = await thermalService
        .getPreferredPrintFormat();
    final String? savedUsbFormat = await usbService.getPreferredPrintFormat();
    final String? savedWifiFormat = await wifiService.getPreferredPrintFormat();
    final bool savedEscPosImageFallback =
        await storage.getPreferredEscPosImageFallbackEnabled() ?? true;
    final double savedMyanmarFontScale =
        await storage.getMyanmarFontScale() ?? 1.0;
    final double savedLatinFontScale =
        await storage.getLatinFontScale() ?? 1.0;
    final bool savedShowStandaloneReceiptForm =
        await storage.getShowStandaloneReceiptForm() ?? false;
    final String? savedReceiptFooter = await systemSettings
        .fetchRetailPrintFooter();
    final List<ServerPrintFormatOption> formats = await pdfService
        .fetchServerPrintFormats();

    if (!mounted) {
      return;
    }

    _receiptFooterController.text = savedReceiptFooter ?? '';

    setState(() {
      _selectedInterface =
          savedInterface ??
          (savedWifiPrinter != null
              ? PrinterInterface.wifi
              : savedUsbPrinter != null
              ? PrinterInterface.usb
              : PrinterInterface.bluetooth);
      _thermalPrinter = savedThermalPrinter;
      _usbPrinter = savedUsbPrinter;
      _wifiPrinter = savedWifiPrinter;
      _thermalPaperSize =
          savedThermalPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      _usbPaperSize =
          savedUsbPrinter?.paperSize ?? ThermalPrinterPaperSize.mm58;
      _wifiPaperSize =
          savedWifiPrinter?.paperSize ?? ThermalPrinterPaperSize.mm80;
      _thermalFormat = savedThermalFormat;
      _usbFormat = savedUsbFormat;
      _wifiFormat = savedWifiFormat;
      _useEscPosImageFallback = savedEscPosImageFallback;
      _myanmarFontScale = savedMyanmarFontScale;
      _latinFontScale = savedLatinFontScale;
      _showStandaloneReceiptForm = savedShowStandaloneReceiptForm;
      _printFormats = formats;
      _isLoading = false;
    });

    // Request permission — shows OS dialog if merely denied, returns
    // immediately without dialog if permanently denied.
    unawaited(_checkBluetoothPermission());
    // Trigger USB discovery so Android surfaces the USB device-access dialog.
    unawaited(ref.read(usbReceiptServiceProvider).discoverUsbPrinters());
  }

  /// Called on page load and after returning from Settings.
  /// Calls request() so the OS dialog appears when permission is merely denied
  /// (not yet permanently denied). When permanently denied, request() returns
  /// immediately without a dialog and we show the "Open Settings" banner.
  Future<void> _checkBluetoothPermission() async {
    if (!mounted) return;
    setState(() {
      _btPerm = _BtPermState.checking;
      _btPermRequesting = true;
    });
    String? result;
    try {
      result = await ref
          .read(thermalReceiptServiceProvider)
          .ensureBluetoothReady(forDiscovery: true)
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      // Treat any hang or unexpected error as a soft denial so the banner
      // appears with a retry button rather than spinning forever.
      result = 'Bluetooth permission check failed. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _btPerm = _btPermStateFrom(result);
      _btPermRequesting = false;
    });
  }

  /// Called when user taps "Allow Bluetooth Access" in the banner.
  /// Same as _checkBluetoothPermission — re-requests permission.
  Future<void> _requestBluetoothPermission() =>
      _checkBluetoothPermission();

  _BtPermState _btPermStateFrom(String? result) {
    if (result == null) return _BtPermState.granted;
    if (result == kBluetoothPermissionPermanentlyDenied) {
      return _BtPermState.permanentlyDenied;
    }
    return _BtPermState.denied;
  }

  Future<void> _openAppSettingsAndRecheck() async {
    await openAppSettings();
    unawaited(_checkBluetoothPermission());
  }

  ThermalPrinterPaperSize get _selectedPaperSize =>
      _selectedInterface == PrinterInterface.bluetooth
      ? _thermalPaperSize
      : _selectedInterface == PrinterInterface.wifi
      ? _wifiPaperSize
      : _usbPaperSize;

  String? get _selectedFormatValue =>
      _selectedInterface == PrinterInterface.bluetooth
      ? _thermalFormat
      : _selectedInterface == PrinterInterface.wifi
      ? _wifiFormat
      : _usbFormat;

  String _selectedFormatLabel(AppLocalizations l10n) {
    final String? selectedValue = _selectedFormatValue;
    if (selectedValue == null || selectedValue.trim().isEmpty) {
      return l10n.standardFormatLabel;
    }
    for (final ServerPrintFormatOption format in _printFormats) {
      if ((format.serverValue ?? '') == selectedValue) {
        return format.serverValue == null ? l10n.standardFormatLabel : format.label;
      }
    }
    return selectedValue;
  }

  String _selectedPrinterLabel(AppLocalizations l10n) {
    if (_selectedInterface == PrinterInterface.bluetooth) {
      return _thermalPrinter?.displayName ?? l10n.noBluetoothPrinterSelectedMessage;
    }
    if (_selectedInterface == PrinterInterface.wifi) {
      return _wifiPrinter?.displayName ?? l10n.chooseWifiPrinterFirstMessage;
    }
    return _usbPrinter?.displayName ?? l10n.noUsbPrinterSelectedMessage;
  }

  String _printerInterfaceLabel(
    AppLocalizations l10n,
    PrinterInterface value,
  ) {
    return switch (value) {
      PrinterInterface.bluetooth => l10n.bluetoothLabel,
      PrinterInterface.usb => l10n.usbLabel,
      PrinterInterface.wifi => 'Wi-Fi',
    };
  }

  void _setSelectedPaperSize(ThermalPrinterPaperSize paperSize) {
    setState(() {
      if (_selectedInterface == PrinterInterface.bluetooth) {
        _thermalPaperSize = paperSize;
        final ThermalPrinterConfig? p = _thermalPrinter;
        if (p != null) {
          _thermalPrinter = ThermalPrinterConfig(
            name: p.name,
            macAddress: p.macAddress,
            paperSize: paperSize,
          );
        }
      } else if (_selectedInterface == PrinterInterface.wifi) {
        _wifiPaperSize = paperSize;
        final WifiPrinterConfig? p = _wifiPrinter;
        if (p != null) {
          _wifiPrinter = WifiPrinterConfig(
            name: p.name,
            ipAddress: p.ipAddress,
            port: p.port,
            paperSize: paperSize,
          );
        }
      } else {
        _usbPaperSize = paperSize;
        final UsbPrinterConfig? p = _usbPrinter;
        if (p != null) {
          _usbPrinter = UsbPrinterConfig(
            name: p.name,
            vendorId: p.vendorId,
            productId: p.productId,
            address: p.address,
            paperSize: paperSize,
          );
        }
      }
    });
  }

  Future<ThermalPrinterPickerRefreshResult> _loadThermalPrinterPickerState({
    ThermalPrinterConfig? savedPrinter,
  }) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThermalReceiptService thermalService = ref.read(
      thermalReceiptServiceProvider,
    );
    final String? readyError = await thermalService.ensureBluetoothReady(
      forDiscovery: true,
    );
    if (readyError != null) {
      if (readyError == kBluetoothPermissionPermanentlyDenied && mounted) {
        unawaited(_openAppSettingsAndRecheck());
      }
      return ThermalPrinterPickerRefreshResult(
        printers: _mergeThermalPrinters(
          const <ThermalPrinterDevice>[],
          savedPrinter: savedPrinter,
        ),
        helperMessage: readyError == kBluetoothPermissionPermanentlyDenied
            ? l10n.bluetoothPermissionDeniedMessage
            : l10n.localizedPrinterSetupMessage(readyError),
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
            ? l10n.noBluetoothPrintersFoundMessage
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
            l10n.showingPairedPrintersOnlyMessage,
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
    } else if (_selectedInterface == PrinterInterface.wifi) {
      await _chooseWifiPrinter();
    } else {
      await _chooseUsbPrinter();
    }
  }

  Future<void> _chooseWifiPrinter() async {
    final WifiPrinterConfig? selected = await showWifiPrinterPickerSheet(
      context,
      savedPrinter: _wifiPrinter,
      initialPaperSize: _wifiPaperSize,
      wifiReceiptService: ref.read(wifiReceiptServiceProvider),
    );
    if (!mounted || selected == null) {
      return;
    }
    setState(() {
      _wifiPrinter = selected;
      _wifiPaperSize = selected.paperSize;
    });
  }

  Future<void> _chooseBluetoothPrinter() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
              ? l10n.searchingBluetoothPrintersMessage
              : l10n.salesInvoiceSavedPrinterShownBelowMessage,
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UsbReceiptService usbService = ref.read(usbReceiptServiceProvider);
    final String? readyError = await usbService.ensureUsbReady();
    if (readyError != null) {
      if (mounted) {
        context.showAppError(l10n.localizedPrinterSetupMessage(readyError));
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ServerPrintFormatOption? selectedFormat =
        await showServerPrintFormatPickerSheet(
          context,
          printFormats: _printFormats,
          title: l10n.chooseDefaultPrintFormatTitle,
          description: l10n.chooseDefaultPrintFormatDescription,
          selectedServerValue: _selectedFormatValue,
        );
    if (!mounted || selectedFormat == null) {
      return;
    }

    setState(() {
      if (_selectedInterface == PrinterInterface.bluetooth) {
        _thermalFormat = selectedFormat.serverValue;
      } else if (_selectedInterface == PrinterInterface.wifi) {
        _wifiFormat = selectedFormat.serverValue;
      } else {
        _usbFormat = selectedFormat.serverValue;
      }
    });
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
      final WifiReceiptService wifiService = ref.read(
        wifiReceiptServiceProvider,
      );
      final SystemSettingsRemoteDataSource systemSettings =
          SystemSettingsRemoteDataSource(
            ref.read(salesInvoicesApiClientProvider),
          );

      if (_thermalPrinter != null) {
        await thermalService.savePreferredPrinter(_thermalPrinter!);
      }
      await thermalService.savePreferredPrintFormat(_thermalFormat);

      if (_usbPrinter != null) {
        await usbService.savePreferredPrinter(_usbPrinter!);
      }
      await usbService.savePreferredPrintFormat(_usbFormat);

      if (_wifiPrinter != null) {
        await wifiService.savePreferredPrinter(_wifiPrinter!);
      }
      await wifiService.savePreferredPrintFormat(_wifiFormat);

      await storage.savePreferredPrinterInterface(_selectedInterface);
      await storage.savePreferredEscPosImageFallbackEnabled(
        _useEscPosImageFallback,
      );
      await storage.saveMyanmarFontScale(_myanmarFontScale);
      await storage.saveLatinFontScale(_latinFontScale);
      await storage.saveShowStandaloneReceiptForm(_showStandaloneReceiptForm);
      try {
        await systemSettings.saveRetailPrintFooter(_receiptFooterController.text);
      } catch (_) {
        // Saving the print footer requires Write access to BCN Retail Mobile
        // Settings on the server. Skip silently if the user lacks that permission
        // — the rest of the printer settings are saved locally and still apply.
      }
      ref.invalidate(standaloneReceiptVisibilityProvider);
      if (!mounted) {
        return;
      }
      context.showAppSuccess(l10n.printerSetupSavedMessage);
    } catch (error) {
      if (mounted) {
        context.showAppError(
          l10n.localizedPrinterSetupMessage(
            extractUsefulServerMessage(error) ?? error.toString(),
          ),
        );
      }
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;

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
                    l10n.printerSetupTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _isSaving ? null : _save,
                  child: Text(_isSaving ? l10n.savingLabel : l10n.saveLabel),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: <Widget>[
                Text(
                  l10n.printerSetupIntroMessage,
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
                          l10n.paperSizeLabel,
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
                          l10n.interfaceLabel,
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
                                  label: Text(_printerInterfaceLabel(l10n, value)),
                                  selected: _selectedInterface == value,
                                  onSelected: (bool selected) {
                                    if (!selected) {
                                      return;
                                    }
                                    setState(() {
                                      _selectedInterface = value;
                                    });
                                    if (value == PrinterInterface.bluetooth) {
                                      unawaited(_checkBluetoothPermission());
                                    }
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
                          l10n.printerLabel,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Bluetooth permission gate
                        if (_selectedInterface ==
                            PrinterInterface.bluetooth) ...<Widget>[
                          if (_btPerm == _BtPermState.unknown ||
                              _btPerm == _BtPermState.checking)
                            // OS dialog may be showing — show spinner
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_btPerm == _BtPermState.denied ||
                              _btPerm == _BtPermState.permanentlyDenied)
                            // Permission not granted — show banner
                            _BluetoothPermissionBanner(
                              permanentlyDenied:
                                  _btPerm == _BtPermState.permanentlyDenied,
                              requesting: _btPermRequesting,
                              onRequest: _requestBluetoothPermission,
                              onOpenSettings: _openAppSettingsAndRecheck,
                            )
                          else ...<Widget>[
                            // Permission granted — show printer selection
                            Text(
                              _selectedPrinterLabel(l10n),
                              style: theme.textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.tonalIcon(
                                onPressed: _choosePrinter,
                                icon: const Icon(
                                  Icons.bluetooth_searching_rounded,
                                ),
                                label: Text(l10n.searchLabel),
                              ),
                            ),
                          ],
                        ] else ...<Widget>[
                          // USB / Wi-Fi — no permission gate needed
                          Text(
                            _selectedPrinterLabel(l10n),
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonalIcon(
                              onPressed: _choosePrinter,
                              icon: Icon(
                                _selectedInterface == PrinterInterface.wifi
                                    ? Icons.wifi_find_rounded
                                    : Icons.usb_rounded,
                              ),
                              label: Text(
                                _selectedInterface == PrinterInterface.wifi
                                    ? l10n.chooseWifiPrinterTitle
                                    : l10n.searchLabel,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: Text(l10n.defaultPrintFormatLabel),
                    subtitle: Text(_selectedFormatLabel(l10n)),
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
                    title: Text(l10n.useMyanmarFontLabel),
                  ),
                ),
                if (_useEscPosImageFallback) ...<Widget>[
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      title: Text(l10n.myanmarFontSizeLabel),
                      trailing: Text(
                        '${_myanmarFontScale.toStringAsFixed(1)}×',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Slider(
                        value: _myanmarFontScale,
                        min: 0.8,
                        max: 1.6,
                        divisions: 8,
                        label: '${_myanmarFontScale.toStringAsFixed(1)}×',
                        onChanged: (double v) =>
                            setState(() => _myanmarFontScale = v),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    title: Text(l10n.latinFontSizeLabel),
                    trailing: Text(
                      '${_latinFontScale.toStringAsFixed(1)}×',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Slider(
                      value: _latinFontScale,
                      min: 0.8,
                      max: 1.6,
                      divisions: 8,
                      label: '${_latinFontScale.toStringAsFixed(1)}×',
                      onChanged: (double v) =>
                          setState(() => _latinFontScale = v),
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
                          l10n.footerLabel,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.standaloneReceiptFooterDescription,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppHoverClearTextFormField(
                          controller: _receiptFooterController,
                          minLines: 2,
                          maxLines: 5,
                          textInputAction: TextInputAction.newline,
                          decoration: InputDecoration(
                            labelText: l10n.footerLinesLabel,
                            hintText: l10n.footerLinesHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SwitchListTile.adaptive(
                    value: _showStandaloneReceiptForm,
                    onChanged: (bool value) {
                      setState(() {
                        _showStandaloneReceiptForm = value;
                      });
                    },
                    title: Text(l10n.receiptFormTitle),
                    subtitle: Text(l10n.showInSidebarLabel),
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

class _BluetoothPermissionBanner extends StatelessWidget {
  const _BluetoothPermissionBanner({
    required this.permanentlyDenied,
    required this.requesting,
    required this.onRequest,
    required this.onOpenSettings,
  });

  final bool permanentlyDenied;
  final bool requesting;
  final VoidCallback onRequest;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final Color color = theme.colorScheme.error;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.bluetooth_disabled_rounded, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      permanentlyDenied
                          ? l10n.bluetoothPermissionDeniedTitle
                          : l10n.bluetoothLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      permanentlyDenied
                          ? l10n.bluetoothPermissionDeniedMessage
                          : l10n.bluetoothPermissionRequiredMessage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: permanentlyDenied
                ? FilledButton.icon(
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: Text(l10n.openSettingsLabel),
                  )
                : FilledButton.icon(
                    onPressed: requesting ? null : onRequest,
                    icon: requesting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.bluetooth_rounded, size: 18),
                    label: Text(l10n.allowBluetoothAccessLabel),
                  ),
          ),
        ],
      ),
    );
  }
}
