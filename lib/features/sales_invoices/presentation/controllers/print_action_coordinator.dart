import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/printing/app_receipt_models.dart';
import '../../../../core/printing/esc_pos_text_receipt_service.dart';
import '../../../../core/printing/printer_interface.dart';
import '../../../../core/printing/printing_option_sheets.dart';
import '../../../../core/printing/sales_invoice_pdf_service.dart';
import '../../../../core/printing/sales_invoice_receipt_mapper.dart';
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
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import 'sales_invoices_controller.dart';

final printActionCoordinatorProvider = Provider<PrintActionCoordinator>((
  Ref ref,
) {
  return PrintActionCoordinator(
    printService: ref.read(salesInvoicePdfServiceProvider),
    escPosTextReceiptService: ref.read(escPosTextReceiptServiceProvider),
    thermalReceiptService: ref.read(thermalReceiptServiceProvider),
    usbReceiptService: ref.read(usbReceiptServiceProvider),
    wifiReceiptService: ref.read(wifiReceiptServiceProvider),
    salesInvoicesController: ref.read(salesInvoicesControllerProvider.notifier),
    storageService: ref.read(secureStorageServiceProvider),
    loadRetailPrintFooter: SystemSettingsRemoteDataSource(
      ref.read(salesInvoicesApiClientProvider),
    ).fetchRetailPrintFooter,
    logger: ref.read(appLoggerProvider),
  );
});

enum _ServerPdfAction { print, share }

typedef SalesInvoicePrintOptionSelector =
    Future<SalesInvoicePrintOption?> Function(
      BuildContext context, {
      required bool hasSavedThermalPrinter,
      required bool hasSavedUsbPrinter,
      bool hasSavedWifiPrinter,
    });

typedef ServerPrintFormatSelector =
    Future<ServerPrintFormatOption?> Function(
      BuildContext context, {
      required List<ServerPrintFormatOption> printFormats,
      String title,
      String description,
      String? selectedServerValue,
    });

typedef ThermalPrinterSelector =
    Future<ThermalPrinterConfig?> Function(
      BuildContext context, {
      required List<ThermalPrinterDevice> printers,
      ThermalPrinterConfig? savedPrinter,
      String? helperMessage,
      Future<bool> Function(ThermalPrinterDevice printer)? onPair,
      Future<ThermalPrinterPickerRefreshResult> Function()? onRefreshPrinters,
      bool autoRefresh,
    });

typedef UsbPrinterSelector =
    Future<UsbPrinterConfig?> Function(
      BuildContext context, {
      required List<UsbPrinterDevice> printers,
      UsbPrinterConfig? savedPrinter,
    });

typedef WifiPrinterSelector =
    Future<WifiPrinterConfig?> Function(
      BuildContext context, {
      WifiPrinterConfig? savedPrinter,
    });

typedef RetailPrintFooterLoader = Future<String?> Function();

class _ThermalPrinterLookupResult {
  const _ThermalPrinterLookupResult({
    required this.printers,
    this.helperMessage,
  });

  final List<ThermalPrinterDevice> printers;
  final String? helperMessage;
}

class _ConfiguredPrinterSetup {
  const _ConfiguredPrinterSetup.bluetooth({
    required ThermalPrinterConfig printer,
    required this.selectedFormat,
  }) : interface = PrinterInterface.bluetooth,
       thermalPrinter = printer,
       usbPrinter = null,
       wifiPrinter = null;

  const _ConfiguredPrinterSetup.usb({
    required UsbPrinterConfig printer,
    required this.selectedFormat,
  }) : interface = PrinterInterface.usb,
       thermalPrinter = null,
       usbPrinter = printer,
       wifiPrinter = null;

  const _ConfiguredPrinterSetup.wifi({
    required WifiPrinterConfig printer,
    required this.selectedFormat,
  }) : interface = PrinterInterface.wifi,
       thermalPrinter = null,
       usbPrinter = null,
       wifiPrinter = printer;

  final PrinterInterface interface;
  final ThermalPrinterConfig? thermalPrinter;
  final UsbPrinterConfig? usbPrinter;
  final WifiPrinterConfig? wifiPrinter;
  final ServerPrintFormatOption selectedFormat;
}

class _CachedPreparedInvoice {
  _CachedPreparedInvoice(this.invoice) : cachedAt = DateTime.now();

  final SalesInvoiceEntity invoice;
  final DateTime cachedAt;
}

class _CachedNativeReceiptBytes {
  _CachedNativeReceiptBytes(List<int> bytes)
    : bytes = List<int>.unmodifiable(bytes),
      cachedAt = DateTime.now();

  final List<int> bytes;
  final DateTime cachedAt;
}

class PrintActionCoordinator {
  static const Set<String> _narrowPaperDenseFormats = <String>{
    'sales invoice print',
    'sales auditing voucher',
    'pos si v3',
  };
  static const Duration _preparedInvoiceCacheLifetime = Duration(seconds: 90);
  static const int _maxPreparedInvoiceCacheEntries = 2;
  static const int _maxNativeReceiptCacheEntries = 2;
  static const String _standardPrintFormatStorageValue = '__standard__';

  PrintActionCoordinator({
    required SalesInvoicePdfService printService,
    EscPosTextReceiptService? escPosTextReceiptService,
    required ThermalReceiptService thermalReceiptService,
    required UsbReceiptService usbReceiptService,
    required WifiReceiptService wifiReceiptService,
    required SalesInvoicesController salesInvoicesController,
    SecureStorageService? storageService,
    SalesInvoicePrintOptionSelector selectPrintOption =
        showSalesInvoicePrintOptionsSheet,
    ServerPrintFormatSelector selectServerPrintFormat =
        showServerPrintFormatPickerSheet,
    ThermalPrinterSelector selectThermalPrinter = showThermalPrinterPickerSheet,
    UsbPrinterSelector selectUsbPrinter = showUsbPrinterPickerSheet,
    WifiPrinterSelector selectWifiPrinter = _defaultShowWifiPrinterPickerSheet,
    RetailPrintFooterLoader? loadRetailPrintFooter,
    Talker? logger,
  }) : _printService = printService,
       _escPosTextReceiptService =
           escPosTextReceiptService ?? EscPosTextReceiptService(),
       _thermalReceiptService = thermalReceiptService,
       _usbReceiptService = usbReceiptService,
       _wifiReceiptService = wifiReceiptService,
       _salesInvoicesController = salesInvoicesController,
       _storageService = storageService,
       _selectPrintOption = selectPrintOption,
       _selectServerPrintFormat = selectServerPrintFormat,
       _selectThermalPrinter = selectThermalPrinter,
       _selectUsbPrinter = selectUsbPrinter,
       _selectWifiPrinter = selectWifiPrinter,
       _loadRetailPrintFooter = loadRetailPrintFooter,
       _logger = logger,
       _salesInvoiceReceiptMapper = const SalesInvoiceReceiptMapper();

  static Future<WifiPrinterConfig?> _defaultShowWifiPrinterPickerSheet(
    BuildContext context, {
    WifiPrinterConfig? savedPrinter,
  }) {
    return showWifiPrinterPickerSheet(context, savedPrinter: savedPrinter);
  }

  final SalesInvoicePdfService _printService;
  final EscPosTextReceiptService _escPosTextReceiptService;
  final ThermalReceiptService _thermalReceiptService;
  final UsbReceiptService _usbReceiptService;
  final WifiReceiptService _wifiReceiptService;
  final SalesInvoicesController _salesInvoicesController;
  final SecureStorageService? _storageService;
  final SalesInvoicePrintOptionSelector _selectPrintOption;
  final ServerPrintFormatSelector _selectServerPrintFormat;
  final ThermalPrinterSelector _selectThermalPrinter;
  final UsbPrinterSelector _selectUsbPrinter;
  final WifiPrinterSelector _selectWifiPrinter;
  final RetailPrintFooterLoader? _loadRetailPrintFooter;
  final Talker? _logger;
  final SalesInvoiceReceiptMapper _salesInvoiceReceiptMapper;
  final Map<String, _CachedPreparedInvoice> _preparedInvoiceCache =
      <String, _CachedPreparedInvoice>{};
  final Map<String, _CachedNativeReceiptBytes> _nativeReceiptBytesCache =
      <String, _CachedNativeReceiptBytes>{};

  AppLocalizations? _lookupLocalizations(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  String _localizedOrFallback(
    BuildContext context, {
    required String fallback,
    required String Function(AppLocalizations l10n) lookup,
  }) {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    return l10n == null ? fallback : lookup(l10n);
  }

  Future<void> printWithSavedSetup(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    _cachePreparedInvoice(invoice);
    if (_storageService == null) {
      await showPrintActions(context, invoice: invoice);
      return;
    }

    final _ConfiguredPrinterSetup? setup =
        await _resolveConfiguredPrinterSetup();
    if (!context.mounted) {
      return;
    }
    if (setup == null) {
      context.showAppInfo(
        _localizedOrFallback(
          context,
          fallback: 'Open Printer Setup and choose a printer before printing.',
          lookup: (AppLocalizations l10n) =>
              l10n.openPrinterSetupChoosePrinterBeforePrintingMessage,
        ),
      );
      context.go(AppNavigationConfig.printerSetupRoute);
      return;
    }

    final String? errorMessage = await _runSavedSetup(
      context,
      invoice: invoice,
      setup: setup,
    );
    if (!context.mounted || errorMessage == null) {
      return;
    }
    _showRetryablePrintError(
      context,
      message: errorMessage,
      onRetry: () => _runSavedSetup(context, invoice: invoice, setup: setup),
    );
  }

  Future<void> prepareSavedSetup(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    _cachePreparedInvoice(invoice);
    if (_storageService == null) {
      return;
    }
    final _ConfiguredPrinterSetup? setup =
        await _resolveConfiguredPrinterSetup();
    if (setup == null || !context.mounted) {
      return;
    }
    unawaited(_primeConfiguredSetup(invoice: invoice, setup: setup));
  }

  Future<void> prepareSavedSetupForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    if (_storageService == null) {
      return;
    }
    final _ConfiguredPrinterSetup? setup =
        await _resolveConfiguredPrinterSetup();
    if (setup == null || !context.mounted) {
      return;
    }
    final String normalizedInvoiceId = salesInvoiceId.trim();
    if (normalizedInvoiceId.isEmpty) {
      return;
    }
    final SalesInvoiceEntity? invoice =
        _readPreparedInvoiceCache(normalizedInvoiceId) ??
        await _loadInvoiceSilently(normalizedInvoiceId);
    if (invoice == null || !context.mounted) {
      return;
    }
    _cachePreparedInvoice(invoice);
    unawaited(_primeConfiguredSetup(invoice: invoice, setup: setup));
  }

  Future<void> printWithSavedSetupForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    if (_storageService == null) {
      await showPrintActionsForId(context, salesInvoiceId: salesInvoiceId);
      return;
    }

    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'load_invoice_started',
      details: <String, dynamic>{'invoiceId': salesInvoiceId},
    );
    final String normalizedInvoiceId = salesInvoiceId.trim();
    final SalesInvoiceEntity? invoice =
        _readPreparedInvoiceCache(normalizedInvoiceId) ??
        await _loadInvoiceWithBlockingDialog(
          context,
          normalizedInvoiceId,
          onRetry: () => printWithSavedSetupForId(
            context,
            salesInvoiceId: normalizedInvoiceId,
          ),
        );
    if (!context.mounted || invoice == null) {
      return;
    }
    await printWithSavedSetup(context, invoice: invoice);
  }

  Future<void> showPrintActions(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    final ThermalPrinterConfig? savedPrinter = await _thermalReceiptService
        .getSavedPrinter();
    final UsbPrinterConfig? savedUsbPrinter = await _usbReceiptService
        .getSavedPrinter();
    final WifiPrinterConfig? savedWifiPrinter = await _wifiReceiptService
        .getSavedPrinter();
    if (!context.mounted) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'show_actions_opened',
      details: <String, dynamic>{
        'invoiceId': invoice.id,
        'hasSavedThermalPrinter': savedPrinter != null,
        'hasSavedUsbPrinter': savedUsbPrinter != null,
        'hasSavedWifiPrinter': savedWifiPrinter != null,
      },
    );

    final SalesInvoicePrintOption? selectedOption = await _selectPrintOption(
      context,
      hasSavedThermalPrinter: savedPrinter != null,
      hasSavedUsbPrinter: savedUsbPrinter != null,
      hasSavedWifiPrinter: savedWifiPrinter != null,
    );
    if (!context.mounted || selectedOption == null) {
      return;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'option_selected',
      details: <String, dynamic>{
        'invoiceId': invoice.id,
        'option': selectedOption.name,
      },
    );

    final String? errorMessage = await _runSelectedOption(
      context,
      invoice: invoice,
      selectedOption: selectedOption,
    );
    if (!context.mounted || errorMessage == null) {
      return;
    }
    appTraceWarning(
      _logger,
      AppTraceDomain.print,
      stage: 'action_failed',
      details: <String, dynamic>{
        'invoiceId': invoice.id,
        'option': selectedOption.name,
        'message': errorMessage,
      },
    );
    _showRetryablePrintError(
      context,
      message: errorMessage,
      onRetry: () => _runSelectedOption(
        context,
        invoice: invoice,
        selectedOption: selectedOption,
      ),
    );
  }

  Future<void> showPrintActionsForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'load_invoice_started',
      details: <String, dynamic>{'invoiceId': salesInvoiceId},
    );
    final String normalizedInvoiceId = salesInvoiceId.trim();
    final SalesInvoiceEntity? invoice =
        _readPreparedInvoiceCache(normalizedInvoiceId) ??
        await _loadInvoiceWithBlockingDialog(
          context,
          normalizedInvoiceId,
          onRetry: () => showPrintActionsForId(
            context,
            salesInvoiceId: normalizedInvoiceId,
          ),
        );
    if (!context.mounted || invoice == null) {
      return;
    }
    await showPrintActions(context, invoice: invoice);
  }

  Future<_ConfiguredPrinterSetup?> _resolveConfiguredPrinterSetup() async {
    final SecureStorageService? storageService = _storageService;
    if (storageService == null) {
      return null;
    }

    final PrinterInterface? preferredInterface = await storageService
        .getPreferredPrinterInterface();
    final ThermalPrinterConfig? thermalPrinter = await _thermalReceiptService
        .getSavedPrinter();
    final UsbPrinterConfig? usbPrinter = await _usbReceiptService
        .getSavedPrinter();
    final WifiPrinterConfig? wifiPrinter = await _wifiReceiptService
        .getSavedPrinter();
    final PrinterInterface? configuredInterface = _pickConfiguredInterface(
      preferredInterface: preferredInterface,
      thermalPrinter: thermalPrinter,
      usbPrinter: usbPrinter,
      wifiPrinter: wifiPrinter,
    );
    if (configuredInterface == null) {
      return null;
    }

    if (configuredInterface == PrinterInterface.bluetooth) {
      final ThermalPrinterConfig printer = thermalPrinter!;
      final ServerPrintFormatOption selectedFormat =
          await _resolveSavedServerPrintFormat(
            loadPreferredFormat: _thermalReceiptService.getPreferredPrintFormat,
            paperSize: printer.paperSize,
          );
      return _ConfiguredPrinterSetup.bluetooth(
        printer: printer,
        selectedFormat: selectedFormat,
      );
    }

    if (configuredInterface == PrinterInterface.wifi) {
      final WifiPrinterConfig printer = wifiPrinter!;
      final ServerPrintFormatOption selectedFormat =
          await _resolveSavedServerPrintFormat(
            loadPreferredFormat: _wifiReceiptService.getPreferredPrintFormat,
            paperSize: printer.paperSize,
          );
      return _ConfiguredPrinterSetup.wifi(
        printer: printer,
        selectedFormat: selectedFormat,
      );
    }

    final UsbPrinterConfig printer = usbPrinter!;
    final ServerPrintFormatOption selectedFormat =
        await _resolveSavedServerPrintFormat(
          loadPreferredFormat: _usbReceiptService.getPreferredPrintFormat,
          paperSize: printer.paperSize,
        );
    return _ConfiguredPrinterSetup.usb(
      printer: printer,
      selectedFormat: selectedFormat,
    );
  }

  PrinterInterface? _pickConfiguredInterface({
    required PrinterInterface? preferredInterface,
    required ThermalPrinterConfig? thermalPrinter,
    required UsbPrinterConfig? usbPrinter,
    required WifiPrinterConfig? wifiPrinter,
  }) {
    if (preferredInterface == PrinterInterface.bluetooth &&
        thermalPrinter != null) {
      return PrinterInterface.bluetooth;
    }
    if (preferredInterface == PrinterInterface.usb && usbPrinter != null) {
      return PrinterInterface.usb;
    }
    if (preferredInterface == PrinterInterface.wifi && wifiPrinter != null) {
      return PrinterInterface.wifi;
    }
    if (thermalPrinter != null) {
      return PrinterInterface.bluetooth;
    }
    if (usbPrinter != null) {
      return PrinterInterface.usb;
    }
    if (wifiPrinter != null) {
      return PrinterInterface.wifi;
    }
    return null;
  }

  Future<ServerPrintFormatOption> _resolveSavedServerPrintFormat({
    required Future<String?> Function() loadPreferredFormat,
    required ThermalPrinterPaperSize paperSize,
  }) async {
    final String normalizedPreferredFormat =
        (await loadPreferredFormat())?.trim() ?? '';
    if (_isStoredStandardPrintFormat(normalizedPreferredFormat)) {
      return const ServerPrintFormatOption.standard();
    }
    final String loweredPreferredFormat = normalizedPreferredFormat
        .toLowerCase();

    if (normalizedPreferredFormat.isNotEmpty &&
        (paperSize != ThermalPrinterPaperSize.mm58 ||
            !_narrowPaperDenseFormats.contains(loweredPreferredFormat))) {
      return ServerPrintFormatOption(
        label: normalizedPreferredFormat,
        serverValue: normalizedPreferredFormat,
      );
    }

    if (normalizedPreferredFormat.isEmpty &&
        paperSize != ThermalPrinterPaperSize.mm58) {
      return const ServerPrintFormatOption.standard();
    }

    final List<ServerPrintFormatOption> formats = await _printService
        .fetchServerPrintFormats();
    final ServerPrintFormatOption? thermalFriendlyFormat = _findFormatByName(
      formats,
      'POS Receipt',
    );

    if (paperSize == ThermalPrinterPaperSize.mm58 &&
        thermalFriendlyFormat != null &&
        (normalizedPreferredFormat.isEmpty ||
            _narrowPaperDenseFormats.contains(loweredPreferredFormat))) {
      return thermalFriendlyFormat;
    }

    if (normalizedPreferredFormat.isEmpty) {
      return const ServerPrintFormatOption.standard();
    }

    for (final ServerPrintFormatOption format in formats) {
      if ((format.serverValue ?? '') == normalizedPreferredFormat) {
        return format;
      }
    }
    return const ServerPrintFormatOption.standard();
  }

  bool _isStoredStandardPrintFormat(String? value) {
    return (value ?? '').trim() == _standardPrintFormatStorageValue;
  }

  String _storedPrintFormatValueFor(ServerPrintFormatOption format) {
    return (format.serverValue ?? _standardPrintFormatStorageValue).trim();
  }

  String? _selectedServerValueForPicker(String? rawValue) {
    final String normalized = (rawValue ?? '').trim();
    if (normalized.isEmpty || _isStoredStandardPrintFormat(normalized)) {
      return null;
    }
    return normalized;
  }

  bool _usesNativeStandardReceipt(ServerPrintFormatOption format) {
    return format.serverValue == null;
  }

  ServerPrintFormatOption? _findFormatByName(
    List<ServerPrintFormatOption> formats,
    String name,
  ) {
    final String normalizedName = name.trim().toLowerCase();
    for (final ServerPrintFormatOption format in formats) {
      final String normalizedServerValue = (format.serverValue ?? '')
          .trim()
          .toLowerCase();
      final String normalizedLabel = format.label.trim().toLowerCase();
      if (normalizedServerValue == normalizedName ||
          normalizedLabel == normalizedName) {
        return format;
      }
    }
    return null;
  }

  Future<String?> _runSavedSetup(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required _ConfiguredPrinterSetup setup,
  }) {
    if (setup.interface == PrinterInterface.bluetooth) {
      if (_usesNativeStandardReceipt(setup.selectedFormat)) {
        return _printThermalNativeReceipt(
          context: context,
          invoice: invoice,
          printer: setup.thermalPrinter!,
        );
      }
      return _printThermalServerReceipt(
        context: context,
        invoice: invoice,
        printer: setup.thermalPrinter!,
        selectedFormat: setup.selectedFormat,
      );
    }
    if (setup.interface == PrinterInterface.wifi) {
      if (_usesNativeStandardReceipt(setup.selectedFormat)) {
        return _printWifiNativeReceipt(
          context: context,
          invoice: invoice,
          printer: setup.wifiPrinter!,
        );
      }
      return _printWifiServerReceipt(
        context: context,
        invoice: invoice,
        printer: setup.wifiPrinter!,
        selectedFormat: setup.selectedFormat,
      );
    }
    if (_usesNativeStandardReceipt(setup.selectedFormat)) {
      return _printUsbNativeReceipt(
        context: context,
        invoice: invoice,
        printer: setup.usbPrinter!,
      );
    }
    return _printUsbServerReceipt(
      context: context,
      invoice: invoice,
      printer: setup.usbPrinter!,
      selectedFormat: setup.selectedFormat,
    );
  }

  Future<T> _runWithPrintLoadingDialog<T>(
    BuildContext context, {
    required String message,
    required Future<T> Function() operation,
  }) async {
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        return PopScope(
          canPop: false,
          child: Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 32,
              vertical: 24,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(strokeWidth: 2.8),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Printing',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    try {
      return await operation();
    } finally {
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  Future<SalesInvoiceEntity?> _loadInvoiceWithBlockingDialog(
    BuildContext context,
    String salesInvoiceId, {
    Future<void> Function()? onRetry,
  }) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          canPop: false,
          child: Dialog(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(),
                  SizedBox(width: 16),
                  Flexible(
                    child: Text(
                      l10n?.salesInvoiceLoadingInvoiceDetailsForPrintingMessage ??
                          'Loading invoice details for printing...',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    try {
      final SalesInvoiceEntity invoice = await _salesInvoicesController
          .getSalesInvoiceDetail(salesInvoiceId);
      _cachePreparedInvoice(invoice);
      appTraceInfo(
        _logger,
        AppTraceDomain.print,
        stage: 'load_invoice_succeeded',
        details: <String, dynamic>{'invoiceId': salesInvoiceId},
      );
      return invoice;
    } catch (_) {
      appTraceWarning(
        _logger,
        AppTraceDomain.print,
        stage: 'load_invoice_failed',
        details: <String, dynamic>{'invoiceId': salesInvoiceId},
      );
      if (context.mounted) {
        context.showAppRetryError(
          l10n?.salesInvoiceUnableToLoadInvoiceDetailsForPrintingMessage ??
              'Unable to load invoice details for printing.',
          onRetry:
              onRetry ??
              () => showPrintActionsForId(
                context,
                salesInvoiceId: salesInvoiceId,
              ),
        );
      }
      return null;
    } finally {
      if (navigator.mounted && navigator.canPop()) {
        navigator.pop();
      }
    }
  }

  Future<SalesInvoiceEntity?> _loadInvoiceSilently(
    String salesInvoiceId,
  ) async {
    try {
      final SalesInvoiceEntity invoice = await _salesInvoicesController
          .getSalesInvoiceDetail(salesInvoiceId);
      _cachePreparedInvoice(invoice);
      return invoice;
    } catch (_) {
      return null;
    }
  }

  void _cachePreparedInvoice(SalesInvoiceEntity invoice) {
    final String invoiceId = invoice.id.trim();
    if (invoiceId.isEmpty) {
      return;
    }
    _preparedInvoiceCache[invoiceId] = _CachedPreparedInvoice(invoice);
    _prunePreparedInvoiceCache();
  }

  SalesInvoiceEntity? _readPreparedInvoiceCache(String salesInvoiceId) {
    _prunePreparedInvoiceCache();
    return _preparedInvoiceCache[salesInvoiceId]?.invoice;
  }

  void _prunePreparedInvoiceCache() {
    final DateTime now = DateTime.now();
    final List<String> expiredKeys = _preparedInvoiceCache.entries
        .where(
          (MapEntry<String, _CachedPreparedInvoice> entry) =>
              now.difference(entry.value.cachedAt) >
              _preparedInvoiceCacheLifetime,
        )
        .map((MapEntry<String, _CachedPreparedInvoice> entry) => entry.key)
        .toList(growable: false);
    for (final String key in expiredKeys) {
      _preparedInvoiceCache.remove(key);
    }
    final List<String> expiredNativeKeys = _nativeReceiptBytesCache.entries
        .where(
          (MapEntry<String, _CachedNativeReceiptBytes> entry) =>
              now.difference(entry.value.cachedAt) >
              _preparedInvoiceCacheLifetime,
        )
        .map((MapEntry<String, _CachedNativeReceiptBytes> entry) => entry.key)
        .toList(growable: false);
    for (final String key in expiredNativeKeys) {
      _nativeReceiptBytesCache.remove(key);
    }
    while (_preparedInvoiceCache.length > _maxPreparedInvoiceCacheEntries) {
      final String oldestKey = _preparedInvoiceCache.entries
          .reduce(
            (
              MapEntry<String, _CachedPreparedInvoice> left,
              MapEntry<String, _CachedPreparedInvoice> right,
            ) => left.value.cachedAt.isBefore(right.value.cachedAt)
                ? left
                : right,
          )
          .key;
      _preparedInvoiceCache.remove(oldestKey);
    }
    while (_nativeReceiptBytesCache.length > _maxNativeReceiptCacheEntries) {
      final String oldestKey = _nativeReceiptBytesCache.entries
          .reduce(
            (
              MapEntry<String, _CachedNativeReceiptBytes> left,
              MapEntry<String, _CachedNativeReceiptBytes> right,
            ) => left.value.cachedAt.isBefore(right.value.cachedAt)
                ? left
                : right,
          )
          .key;
      _nativeReceiptBytesCache.remove(oldestKey);
    }
  }

  String _nativeReceiptCacheKey({
    required String invoiceId,
    required ThermalPrinterPaperSize paperSize,
  }) {
    return '${invoiceId.trim()}::${paperSize.name}';
  }

  void _cacheNativeReceiptBytes({
    required String invoiceId,
    required ThermalPrinterPaperSize paperSize,
    required List<int> bytes,
  }) {
    final String normalizedInvoiceId = invoiceId.trim();
    if (normalizedInvoiceId.isEmpty || bytes.isEmpty) {
      return;
    }
    _nativeReceiptBytesCache[_nativeReceiptCacheKey(
      invoiceId: normalizedInvoiceId,
      paperSize: paperSize,
    )] = _CachedNativeReceiptBytes(
      bytes,
    );
    _prunePreparedInvoiceCache();
  }

  List<int>? _readNativeReceiptBytes({
    required String invoiceId,
    required ThermalPrinterPaperSize paperSize,
  }) {
    _prunePreparedInvoiceCache();
    final _CachedNativeReceiptBytes? cached =
        _nativeReceiptBytesCache[_nativeReceiptCacheKey(
          invoiceId: invoiceId,
          paperSize: paperSize,
        )];
    if (cached == null) {
      return null;
    }
    return List<int>.from(cached.bytes);
  }

  void _releaseSuccessfulPrintBytes(String invoiceId) {
    final String normalizedInvoiceId = invoiceId.trim();
    if (normalizedInvoiceId.isEmpty) {
      return;
    }
    _nativeReceiptBytesCache.removeWhere(
      (String key, _CachedNativeReceiptBytes _) =>
          key.startsWith('$normalizedInvoiceId::'),
    );
    _printService.clearCachedPdf(invoiceId: normalizedInvoiceId);
  }

  Future<ThermalPrinterPickerRefreshResult> _loadThermalPrinterPickerState({
    ThermalPrinterConfig? savedPrinter,
    required AppLocalizations? l10n,
  }) async {
    final String? readyError = await _thermalReceiptService
        .ensureBluetoothReady(forDiscovery: true);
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
      final List<ThermalPrinterDevice> discoveredPrinters =
          await _thermalReceiptService.discoverNearbyPrinters();
      final List<ThermalPrinterDevice> mergedPrinters = _mergeThermalPrinters(
        discoveredPrinters,
        savedPrinter: savedPrinter,
      );
      return ThermalPrinterPickerRefreshResult(
        printers: mergedPrinters,
        helperMessage: mergedPrinters.isEmpty
            ? (l10n?.noBluetoothPrintersFoundMessage ??
                  'Make sure the printer is on and Bluetooth is enabled, then refresh again.')
            : null,
      );
    } catch (_) {
      final List<ThermalPrinterConfig> pairedConfigs =
          await _thermalReceiptService.getPairedPrinters();
      final List<ThermalPrinterDevice> mergedPrinters = _mergeThermalPrinters(
        pairedConfigs
            .map(
              (ThermalPrinterConfig printer) => ThermalPrinterDevice(
                name: printer.name,
                macAddress: printer.macAddress,
                isPaired: true,
              ),
            )
            .toList(growable: false),
        savedPrinter: savedPrinter,
      );
      return ThermalPrinterPickerRefreshResult(
        printers: mergedPrinters,
        helperMessage: mergedPrinters.isEmpty
            ? (l10n?.unableToSearchBluetoothPrintersMessage ??
                  'Unable to search Bluetooth printers right now. Make sure Bluetooth is on and try again.')
            : (l10n?.showingPairedPrintersOnlyMessage ??
                  'Nearby scan did not finish. Showing paired printers only.'),
      );
    }
  }

  Future<String?> _handleServerPdfAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required _ServerPdfAction action,
  }) async {
    final ServerPrintFormatOption? selectedFormat =
        await _chooseServerPrintFormat(context);
    if (!context.mounted || selectedFormat == null) {
      return null;
    }
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'server_format_selected',
      details: <String, dynamic>{
        'invoiceId': invoice.id,
        'action': action.name,
        'format': selectedFormat.serverValue,
      },
    );

    final String? errorMessage;
    if (action == _ServerPdfAction.share) {
      errorMessage = await _runWithPrintLoadingDialog(
        context,
        message: _localizedOrFallback(
          context,
          fallback: 'Preparing the PDF file for sharing...',
          lookup: (AppLocalizations l10n) =>
              l10n.salesInvoicePreparingPdfForSharingMessage,
        ),
        operation: () => _printService.shareServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      );
    } else {
      errorMessage = await _runWithPrintLoadingDialog(
        context,
        message: _localizedOrFallback(
          context,
          fallback: 'Preparing the PDF and sending it to the printer...',
          lookup: (AppLocalizations l10n) =>
              l10n.salesInvoicePreparingPdfForPrintingMessage,
        ),
        operation: () => _printService.printServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      );
    }
    if (errorMessage == null) {
      _releaseSuccessfulPrintBytes(invoice.id);
      appTraceInfo(
        _logger,
        AppTraceDomain.print,
        stage: 'server_pdf_action_completed',
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'action': action.name,
          'format': selectedFormat.serverValue,
        },
      );
    }
    return errorMessage;
  }

  Future<String?> _handleThermalReceiptAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    final ThermalPrinterConfig? printer = await _ensureThermalPrinterSelected(
      context,
    );
    if (!context.mounted || printer == null) {
      return null;
    }

    final ServerPrintFormatOption?
    selectedFormat = await _chooseServerPrintFormat(
      context,
      title: _localizedOrFallback(
        context,
        fallback: 'Choose Thermal Receipt Format',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceChooseThermalReceiptFormatTitle,
      ),
      description: _localizedOrFallback(
        context,
        fallback:
            'Only server-allowed receipt formats are shown for this Bluetooth printer.',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceThermalReceiptFormatDescription,
      ),
      loadPreferredFormat: _thermalReceiptService.getPreferredPrintFormat,
      savePreferredFormat: _thermalReceiptService.savePreferredPrintFormat,
    );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    if (_usesNativeStandardReceipt(selectedFormat)) {
      return _printThermalNativeReceipt(
        context: context,
        invoice: invoice,
        printer: printer,
      );
    }

    return _printThermalServerReceipt(
      context: context,
      invoice: invoice,
      printer: printer,
      selectedFormat: selectedFormat,
    );
  }

  Future<String?> _printThermalNativeReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required ThermalPrinterConfig printer,
  }) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    return _runWithPrintLoadingDialog(
      context,
      message:
          l10n?.salesInvoicePreparingFastBluetoothReceiptMessage ??
          'Preparing the fast receipt and sending it to the Bluetooth printer...',
      operation: () async {
        final Future<String?> warmConnectionFuture = _thermalReceiptService
            .warmConnection(printer: printer);
        try {
          final List<int> bytes = await _buildNativeReceiptBytes(
            invoice: invoice,
            paperSize: printer.paperSize,
          );
          final String? warmConnectionError = await warmConnectionFuture;
          if (warmConnectionError != null) {
            return warmConnectionError;
          }
          final String? errorMessage = await _thermalReceiptService
              .printEscPosBytes(bytes: bytes, printer: printer);
          if (errorMessage == null) {
            _releaseSuccessfulPrintBytes(invoice.id);
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'thermal_native_receipt_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.macAddress,
                'format': 'Standard',
              },
            );
          }
          return errorMessage;
        } catch (error, stackTrace) {
          appTraceError(
            _logger,
            AppTraceDomain.print,
            stage: 'thermal_native_receipt_render_failed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printer.macAddress,
              'format': 'Standard',
            },
            error: error,
            stackTrace: stackTrace,
          );
          return l10n?.salesInvoiceUnableToPrepareFastThermalReceiptMessage ??
              'Unable to prepare the fast thermal receipt.';
        }
      },
    );
  }

  Future<String?> _printThermalServerReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required ThermalPrinterConfig printer,
    required ServerPrintFormatOption selectedFormat,
  }) async {
    return _printServerReceipt(
      context,
      invoice: invoice,
      printerIdentifier: printer.macAddress,
      printFormat: selectedFormat.serverValue,
      loadingMessage: _localizedOrFallback(
        context,
        fallback:
            'Preparing the receipt and sending it to the Bluetooth printer...',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoicePreparingBluetoothReceiptMessage,
      ),
      stagePrefix: 'thermal',
      warmConnection: () =>
          _thermalReceiptService.warmConnection(printer: printer),
      printPdfReceipt: (Uint8List pdfBytes) => _thermalReceiptService
          .printPdfReceipt(pdfBytes: pdfBytes, printer: printer),
    );
  }

  Future<String?> _handleChooseThermalPrinter(BuildContext context) async {
    final ThermalPrinterConfig? printer = await _selectThermalPrinterOnly(
      context,
    );
    if (!context.mounted || printer == null) {
      return null;
    }

    await _thermalReceiptService.savePreferredPrinter(printer);
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'thermal_printer_saved',
      details: <String, dynamic>{'printer': printer.macAddress},
    );
    return null;
  }

  Future<ThermalPrinterConfig?> _selectThermalPrinterOnly(
    BuildContext context,
  ) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    final ThermalPrinterConfig? savedPrinter = await _thermalReceiptService
        .getSavedPrinter();
    final _ThermalPrinterLookupResult lookupResult =
        _ThermalPrinterLookupResult(
          printers: _mergeThermalPrinters(
            const <ThermalPrinterDevice>[],
            savedPrinter: savedPrinter,
          ),
          helperMessage: savedPrinter == null
              ? (l10n?.searchingBluetoothPrintersMessage ??
                    'Searching Bluetooth printers...')
              : (l10n?.salesInvoiceSavedPrinterShownBelowMessage ??
                    'Saved printer shown below. Refresh to search nearby printers.'),
        );
    if (!context.mounted) {
      return null;
    }

    final ThermalPrinterConfig? selectedPrinter = await _selectThermalPrinter(
      context,
      printers: lookupResult.printers,
      savedPrinter: savedPrinter,
      helperMessage: lookupResult.helperMessage,
      onPair: (ThermalPrinterDevice printer) =>
          _thermalReceiptService.pairPrinter(printer.macAddress),
      onRefreshPrinters: () =>
          _loadThermalPrinterPickerState(
            savedPrinter: savedPrinter,
            l10n: l10n,
          ),
      autoRefresh: true,
    );
    return selectedPrinter;
  }

  Future<ThermalPrinterConfig?> _ensureThermalPrinterSelected(
    BuildContext context,
  ) async {
    final ThermalPrinterConfig? savedPrinter = await _thermalReceiptService
        .getSavedPrinter();
    if (savedPrinter != null) {
      return savedPrinter;
    }
    if (!context.mounted) {
      return null;
    }

    final ThermalPrinterConfig? selectedPrinter =
        await _selectThermalPrinterOnly(context);
    if (!context.mounted || selectedPrinter == null) {
      return null;
    }

    await _thermalReceiptService.savePreferredPrinter(selectedPrinter);
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'thermal_printer_selected',
      details: <String, dynamic>{'printer': selectedPrinter.macAddress},
    );
    return selectedPrinter;
  }

  List<ThermalPrinterDevice> _mergeThermalPrinters(
    List<ThermalPrinterDevice> printers, {
    ThermalPrinterConfig? savedPrinter,
  }) {
    final Map<String, ThermalPrinterDevice> merged =
        <String, ThermalPrinterDevice>{};

    if (savedPrinter != null && savedPrinter.macAddress.trim().isNotEmpty) {
      final String address = savedPrinter.macAddress.trim();
      merged[address] = ThermalPrinterDevice(
        name: savedPrinter.name,
        macAddress: address,
        isPaired: true,
      );
    }

    for (final ThermalPrinterDevice printer in printers) {
      final String address = printer.macAddress.trim();
      if (address.isEmpty) {
        continue;
      }
      merged[address] = printer;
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

  Future<SalesInvoiceEntity> _ensureNativeReceiptInvoiceReady(
    SalesInvoiceEntity invoice, {
    bool allowSilentFetch = false,
  }) async {
    if (invoice.items.isNotEmpty) {
      _cachePreparedInvoice(invoice);
      return invoice;
    }

    final SalesInvoiceEntity? cachedInvoice = _readPreparedInvoiceCache(
      invoice.id,
    );
    if (cachedInvoice != null && cachedInvoice.items.isNotEmpty) {
      return cachedInvoice;
    }

    final SalesInvoiceEntity? loadedInvoice = allowSilentFetch
        ? await _loadInvoiceSilently(invoice.id)
        : await _salesInvoicesController.getSalesInvoiceDetail(invoice.id);
    if (loadedInvoice != null) {
      _cachePreparedInvoice(loadedInvoice);
      return loadedInvoice;
    }

    throw StateError('Unable to load invoice details for native receipt.');
  }

  Future<List<int>> _buildNativeReceiptBytes({
    required SalesInvoiceEntity invoice,
    required ThermalPrinterPaperSize paperSize,
    bool allowSilentFetch = false,
  }) async {
    final List<int>? cachedBytes = _readNativeReceiptBytes(
      invoiceId: invoice.id,
      paperSize: paperSize,
    );
    if (cachedBytes != null) {
      return cachedBytes;
    }

    final SalesInvoiceEntity readyInvoice =
        await _ensureNativeReceiptInvoiceReady(
          invoice,
          allowSilentFetch: allowSilentFetch,
        );
    final bool useImageFallback = await _loadEscPosImageFallbackEnabled();
    final double myanmarFontScale = await _loadMyanmarFontScale();
    final double latinFontScale = await _loadLatinFontScale();
    final List<String>? footerLines = await _loadRetailPrintFooterLines();
    final AppReceiptDocument receipt = _salesInvoiceReceiptMapper.map(
      readyInvoice,
      footerLines: footerLines,
    );
    final List<int> bytes = await _escPosTextReceiptService.buildReceiptBytes(
      receipt: receipt,
      paperSize: paperSize,
      layout: EscPosReceiptLayout.standaloneForm,
      useImageFallback: useImageFallback,
      myanmarFontScale: myanmarFontScale,
      latinFontScale: latinFontScale,
    );
    _cacheNativeReceiptBytes(
      invoiceId: readyInvoice.id,
      paperSize: paperSize,
      bytes: bytes,
    );
    return bytes;
  }

  Future<bool> _loadEscPosImageFallbackEnabled() async {
    final SecureStorageService? storageService = _storageService;
    if (storageService == null) {
      return true;
    }
    return await storageService.getPreferredEscPosImageFallbackEnabled() ??
        true;
  }

  Future<double> _loadMyanmarFontScale() async {
    final SecureStorageService? storageService = _storageService;
    if (storageService == null) return 1.0;
    return await storageService.getMyanmarFontScale() ?? 1.0;
  }

  Future<double> _loadLatinFontScale() async {
    final SecureStorageService? storageService = _storageService;
    if (storageService == null) return 1.0;
    return await storageService.getLatinFontScale() ?? 1.0;
  }

  Future<List<String>?> _loadRetailPrintFooterLines() async {
    final RetailPrintFooterLoader? loadRetailPrintFooter =
        _loadRetailPrintFooter;
    if (loadRetailPrintFooter == null) {
      return null;
    }
    try {
      final String? rawFooter = await loadRetailPrintFooter();
      final List<String> lines = (rawFooter ?? '')
          .split(RegExp(r'\r?\n'))
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false);
      if (lines.isEmpty) {
        return null;
      }
      return lines;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _handleUsbReceiptAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    final String? readyError = await _usbReceiptService.ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }
    if (!context.mounted) {
      return null;
    }
    final UsbPrinterConfig? printerToUse = await _ensureUsbPrinterSelected(
      context,
    );
    if (!context.mounted || printerToUse == null) {
      return null;
    }

    final ServerPrintFormatOption?
    selectedFormat = await _chooseServerPrintFormat(
      context,
      title: _localizedOrFallback(
        context,
        fallback: 'Choose USB Receipt Format',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceChooseUsbReceiptFormatTitle,
      ),
      description: _localizedOrFallback(
        context,
        fallback:
            'Only server-allowed receipt formats are shown for this USB printer.',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceUsbReceiptFormatDescription,
      ),
      loadPreferredFormat: _usbReceiptService.getPreferredPrintFormat,
      savePreferredFormat: _usbReceiptService.savePreferredPrintFormat,
    );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    if (_usesNativeStandardReceipt(selectedFormat)) {
      return _printUsbNativeReceipt(
        context: context,
        invoice: invoice,
        printer: printerToUse,
      );
    }

    return _printUsbServerReceipt(
      context: context,
      invoice: invoice,
      printer: printerToUse,
      selectedFormat: selectedFormat,
    );
  }

  Future<String?> _printUsbNativeReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required UsbPrinterConfig printer,
  }) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    return _runWithPrintLoadingDialog(
      context,
      message:
          l10n?.salesInvoicePreparingFastUsbReceiptMessage ??
          'Preparing the fast receipt and sending it to the USB printer...',
      operation: () async {
        final Future<String?> warmConnectionFuture = _usbReceiptService
            .warmConnection(printer: printer);
        try {
          final List<int> bytes = await _buildNativeReceiptBytes(
            invoice: invoice,
            paperSize: printer.paperSize,
          );
          final String? warmConnectionError = await warmConnectionFuture;
          if (warmConnectionError != null) {
            return warmConnectionError;
          }
          final String? errorMessage = await _usbReceiptService
              .printEscPosBytes(bytes: bytes, printer: printer);
          if (errorMessage == null) {
            _releaseSuccessfulPrintBytes(invoice.id);
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'usb_native_receipt_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.vendorProductKey,
                'format': 'Standard',
              },
            );
          }
          return errorMessage;
        } catch (error, stackTrace) {
          appTraceError(
            _logger,
            AppTraceDomain.print,
            stage: 'usb_native_receipt_render_failed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printer.vendorProductKey,
              'format': 'Standard',
            },
            error: error,
            stackTrace: stackTrace,
          );
          return l10n?.salesInvoiceUnableToPrepareFastUsbReceiptMessage ??
              'Unable to prepare the fast USB receipt.';
        }
      },
    );
  }

  Future<String?> _printUsbServerReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required UsbPrinterConfig printer,
    required ServerPrintFormatOption selectedFormat,
  }) async {
    return _printServerReceipt(
      context,
      invoice: invoice,
      printerIdentifier: printer.vendorProductKey,
      printFormat: selectedFormat.serverValue,
      loadingMessage: _localizedOrFallback(
        context,
        fallback: 'Preparing the receipt and sending it to the USB printer...',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoicePreparingUsbReceiptMessage,
      ),
      stagePrefix: 'usb',
      warmConnection: () => _usbReceiptService.warmConnection(printer: printer),
      printPdfReceipt: (Uint8List pdfBytes) => _usbReceiptService
          .printPdfReceipt(pdfBytes: pdfBytes, printer: printer),
    );
  }

  Future<String?> _printServerReceipt(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required String printerIdentifier,
    required String? printFormat,
    required String loadingMessage,
    required String stagePrefix,
    required Future<String?> Function() warmConnection,
    required Future<String?> Function(Uint8List pdfBytes) printPdfReceipt,
  }) async {
    return _runWithPrintLoadingDialog(
      context,
      message: loadingMessage,
      operation: () async {
        final String formatName = _formatNameForLog(printFormat);
        final Future<String?> warmConnectionFuture = warmConnection();
        final Uint8List pdfBytes = await _printService.fetchServerPdfBytes(
          invoice,
          printFormat: printFormat,
        );
        final String? warmConnectionError = await warmConnectionFuture;
        if (warmConnectionError != null) {
          return warmConnectionError;
        }
        final String? errorMessage = await printPdfReceipt(pdfBytes);
        if (errorMessage == null) {
          _releaseSuccessfulPrintBytes(invoice.id);
          appTraceInfo(
            _logger,
            AppTraceDomain.print,
            stage: '${stagePrefix}_pdf_receipt_print_completed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printerIdentifier,
              'format': formatName,
            },
          );
        }
        return errorMessage;
      },
    );
  }

  Future<void> _primeConfiguredSetup({
    required SalesInvoiceEntity invoice,
    required _ConfiguredPrinterSetup setup,
  }) async {
    try {
      final List<Future<void>> tasks = <Future<void>>[];
      if (setup.interface == PrinterInterface.bluetooth) {
        tasks.add(
          _thermalReceiptService
              .warmConnection(printer: setup.thermalPrinter!)
              .then((_) {}),
        );
      } else {
        tasks.add(
          _usbReceiptService
              .warmConnection(printer: setup.usbPrinter!)
              .then((_) {}),
        );
      }

      if (_usesNativeStandardReceipt(setup.selectedFormat)) {
        final ThermalPrinterPaperSize paperSize =
            setup.interface == PrinterInterface.bluetooth
            ? setup.thermalPrinter!.paperSize
            : setup.usbPrinter!.paperSize;
        tasks.add(
          _buildNativeReceiptBytes(
            invoice: invoice,
            paperSize: paperSize,
            allowSilentFetch: true,
          ).then((_) {}),
        );
        await Future.wait(tasks, eagerError: false);
        return;
      }

      tasks.add(
        _printService
            .fetchServerPdfBytes(
              invoice,
              printFormat: setup.selectedFormat.serverValue,
            )
            .then((_) {}),
      );

      await Future.wait(tasks, eagerError: false);
    } catch (_) {
      // Background preparation is a best-effort optimization.
    }
  }

  Future<ServerPrintFormatOption?> _chooseServerPrintFormat(
    BuildContext context, {
    String? title,
    String? description,
    Future<String?> Function()? loadPreferredFormat,
    Future<void> Function(String?)? savePreferredFormat,
  }) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    final List<ServerPrintFormatOption> printFormats = await _printService
        .fetchServerPrintFormats();
    if (!context.mounted) {
      return null;
    }
    final String? selectedServerValue = loadPreferredFormat == null
        ? null
        : _selectedServerValueForPicker(await loadPreferredFormat());
    if (!context.mounted) {
      return null;
    }
    final ServerPrintFormatOption? selectedFormat =
        await _selectServerPrintFormat(
          context,
          printFormats: printFormats,
          title: title ?? l10n?.choosePrintFormatTitle ?? 'Choose Print Format',
          description:
              description ??
              l10n?.useServerPrintFormatForSalesInvoiceDescription ??
              'Use a server print format for this sales invoice.',
          selectedServerValue: selectedServerValue,
        );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }
    if (savePreferredFormat != null) {
      await savePreferredFormat(_storedPrintFormatValueFor(selectedFormat));
    }
    return selectedFormat;
  }

  String _formatNameForLog(String? printFormat) {
    final String normalized = (printFormat ?? '').trim();
    return normalized.isEmpty ? 'Standard' : normalized;
  }

  Future<UsbPrinterConfig?> _selectUsbPrinterOnly(BuildContext context) async {
    final String? readyError = await _usbReceiptService.ensureUsbReady();
    if (readyError != null) {
      return null;
    }

    final UsbPrinterConfig? savedPrinter = await _usbReceiptService
        .getSavedPrinter();
    final List<UsbPrinterDevice> discoveredPrinters = await _usbReceiptService
        .discoverUsbPrinters();
    if (!context.mounted) {
      return null;
    }

    return _selectUsbPrinter(
      context,
      printers: discoveredPrinters,
      savedPrinter: savedPrinter,
    );
  }

  Future<UsbPrinterConfig?> _ensureUsbPrinterSelected(
    BuildContext context,
  ) async {
    final UsbPrinterConfig? savedPrinter = await _usbReceiptService
        .getSavedPrinter();
    if (savedPrinter != null) {
      return savedPrinter;
    }
    if (!context.mounted) {
      return null;
    }

    final UsbPrinterConfig? selectedPrinter = await _selectUsbPrinterOnly(
      context,
    );
    if (!context.mounted || selectedPrinter == null) {
      return null;
    }

    await _usbReceiptService.savePreferredPrinter(selectedPrinter);
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'usb_printer_selected',
      details: <String, dynamic>{'printer': selectedPrinter.vendorProductKey},
    );
    return selectedPrinter;
  }

  Future<String?> _handleChooseUsbPrinter(BuildContext context) async {
    final String? readyError = await _usbReceiptService.ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }

    final UsbPrinterConfig? savedPrinter = await _usbReceiptService
        .getSavedPrinter();
    final List<UsbPrinterDevice> discoveredPrinters = await _usbReceiptService
        .discoverUsbPrinters();
    if (!context.mounted) {
      return null;
    }

    final UsbPrinterConfig? selectedPrinter = await _selectUsbPrinter(
      context,
      printers: discoveredPrinters,
      savedPrinter: savedPrinter,
    );
    if (!context.mounted || selectedPrinter == null) {
      return null;
    }

    await _usbReceiptService.savePreferredPrinter(selectedPrinter);
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'usb_printer_saved',
      details: <String, dynamic>{'printer': selectedPrinter.vendorProductKey},
    );
    return null;
  }

  // ── WiFi receipt handlers ─────────────────────────────────

  Future<String?> _handleWifiReceiptAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    final WifiPrinterConfig? printerToUse = await _ensureWifiPrinterSelected(
      context,
    );
    if (!context.mounted || printerToUse == null) {
      return null;
    }

    final ServerPrintFormatOption? selectedFormat =
        await _chooseServerPrintFormat(
      context,
      title: _localizedOrFallback(
        context,
        fallback: 'Choose Wi-Fi Receipt Format',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceChooseUsbReceiptFormatTitle,
      ),
      description: _localizedOrFallback(
        context,
        fallback: 'Only server-allowed receipt formats are shown for this Wi-Fi printer.',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoiceUsbReceiptFormatDescription,
      ),
      loadPreferredFormat: _wifiReceiptService.getPreferredPrintFormat,
      savePreferredFormat: _wifiReceiptService.savePreferredPrintFormat,
    );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    if (_usesNativeStandardReceipt(selectedFormat)) {
      return _printWifiNativeReceipt(
        context: context,
        invoice: invoice,
        printer: printerToUse,
      );
    }
    return _printWifiServerReceipt(
      context: context,
      invoice: invoice,
      printer: printerToUse,
      selectedFormat: selectedFormat,
    );
  }

  Future<WifiPrinterConfig?> _ensureWifiPrinterSelected(
    BuildContext context,
  ) async {
    final WifiPrinterConfig? saved = await _wifiReceiptService.getSavedPrinter();
    if (saved != null) {
      return saved;
    }
    if (!context.mounted) {
      return null;
    }
    final AppLocalizations? l10n = _lookupLocalizations(context);
    context.showAppError(
      l10n?.chooseWifiPrinterFirstMessage ?? 'Choose a Wi-Fi printer first.',
    );
    return null;
  }

  Future<String?> _printWifiNativeReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required WifiPrinterConfig printer,
  }) async {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    return _runWithPrintLoadingDialog(
      context,
      message: l10n?.salesInvoicePreparingFastUsbReceiptMessage ??
          'Preparing the fast receipt and sending it to the Wi-Fi printer...',
      operation: () async {
        try {
          final List<int> bytes = await _buildNativeReceiptBytes(
            invoice: invoice,
            paperSize: printer.paperSize,
          );
          final String? errorMessage = await _wifiReceiptService.printRawBytes(
            printer: printer,
            bytes: bytes,
          );
          if (errorMessage == null) {
            _releaseSuccessfulPrintBytes(invoice.id);
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'wifi_native_receipt_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.displayName,
                'format': 'Standard',
              },
            );
          }
          return errorMessage;
        } catch (error, stackTrace) {
          appTraceError(
            _logger,
            AppTraceDomain.print,
            stage: 'wifi_native_receipt_render_failed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printer.displayName,
            },
            error: error,
            stackTrace: stackTrace,
          );
          return l10n?.salesInvoiceUnableToPrepareFastUsbReceiptMessage ??
              'Unable to prepare the fast Wi-Fi receipt.';
        }
      },
    );
  }

  Future<String?> _printWifiServerReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required WifiPrinterConfig printer,
    required ServerPrintFormatOption selectedFormat,
  }) {
    return _printServerReceipt(
      context,
      invoice: invoice,
      printerIdentifier: printer.displayName,
      printFormat: selectedFormat.serverValue,
      loadingMessage: _localizedOrFallback(
        context,
        fallback: 'Preparing the receipt and sending it to the Wi-Fi printer...',
        lookup: (AppLocalizations l10n) =>
            l10n.salesInvoicePreparingUsbReceiptMessage,
      ),
      stagePrefix: 'wifi',
      warmConnection: () async => null,
      printPdfReceipt: (Uint8List pdfBytes) =>
          _wifiReceiptService.printPdfBytes(printer: printer, pdfBytes: pdfBytes),
    );
  }

  Future<String?> _handleChooseWifiPrinter(BuildContext context) async {
    final WifiPrinterConfig? savedPrinter = await _wifiReceiptService
        .getSavedPrinter();
    if (!context.mounted) {
      return null;
    }

    final WifiPrinterConfig? selectedPrinter = await _selectWifiPrinter(
      context,
      savedPrinter: savedPrinter,
    );
    if (!context.mounted || selectedPrinter == null) {
      return null;
    }

    await _wifiReceiptService.savePreferredPrinter(selectedPrinter);
    appTraceInfo(
      _logger,
      AppTraceDomain.print,
      stage: 'wifi_printer_saved',
      details: <String, dynamic>{'printer': selectedPrinter.displayName},
    );
    return null;
  }

  Future<String?> _runSelectedOption(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required SalesInvoicePrintOption selectedOption,
  }) {
    if (selectedOption == SalesInvoicePrintOption.printA4Pdf) {
      return _handleServerPdfAction(
        context,
        invoice: invoice,
        action: _ServerPdfAction.print,
      );
    }
    if (selectedOption == SalesInvoicePrintOption.sharePdf) {
      return _handleServerPdfAction(
        context,
        invoice: invoice,
        action: _ServerPdfAction.share,
      );
    }
    if (selectedOption == SalesInvoicePrintOption.thermalReceipt) {
      return _handleThermalReceiptAction(context, invoice: invoice);
    }
    if (selectedOption == SalesInvoicePrintOption.chooseThermalPrinter) {
      return _handleChooseThermalPrinter(context);
    }
    if (selectedOption == SalesInvoicePrintOption.usbReceipt) {
      return _handleUsbReceiptAction(context, invoice: invoice);
    }
    if (selectedOption == SalesInvoicePrintOption.chooseUsbPrinter) {
      return _handleChooseUsbPrinter(context);
    }
    if (selectedOption == SalesInvoicePrintOption.wifiReceipt) {
      return _handleWifiReceiptAction(context, invoice: invoice);
    }
    return _handleChooseWifiPrinter(context);
  }

  void _showRetryablePrintError(
    BuildContext context, {
    required String message,
    required Future<String?> Function() onRetry,
  }) {
    final AppLocalizations? l10n = _lookupLocalizations(context);
    context.showAppRetryError(
      l10n?.localizedPrinterSetupMessage(message) ?? message,
      onRetry: () async {
        final String? retryError = await onRetry();
        if (!context.mounted || retryError == null) {
          return;
        }
        _showRetryablePrintError(
          context,
          message: retryError,
          onRetry: onRetry,
        );
      },
    );
  }

  @visibleForTesting
  SalesInvoicePrintOptionSelector get selectPrintOptionForTest =>
      _selectPrintOption;
}
