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
import '../../../../core/printing/frappe_print_capture_service.dart';
import '../../../../core/printing/frappe_print_view_page.dart';
import '../../../../core/printing/printer_interface.dart';
import '../../../../core/printing/printing_option_sheets.dart';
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
import '../../../auth/domain/entities/session_entity.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import 'sales_invoices_controller.dart';

final printActionCoordinatorProvider = Provider<PrintActionCoordinator>((Ref ref) {
  return PrintActionCoordinator(
    printService: ref.read(salesInvoicePdfServiceProvider),
    printCaptureService: ref.read(frappePrintCaptureServiceProvider),
    thermalReceiptService: ref.read(thermalReceiptServiceProvider),
    usbReceiptService: ref.read(usbReceiptServiceProvider),
    salesInvoicesController: ref.read(salesInvoicesControllerProvider.notifier),
    storageService: ref.read(secureStorageServiceProvider),
    loadSession: () async =>
        ref.read(authControllerProvider).session ??
        await ref.read(secureStorageServiceProvider).getSession(),
    logger: ref.read(appLoggerProvider),
  );
});

enum _ServerPdfAction { print, share }

typedef SalesInvoicePrintOptionSelector =
    Future<SalesInvoicePrintOption?> Function(
      BuildContext context, {
      required bool hasSavedThermalPrinter,
      required bool hasSavedUsbPrinter,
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

typedef SalesInvoiceSessionLoader = Future<SessionEntity?> Function();

typedef SalesInvoicePrintPreviewOpener =
    Future<String?> Function(
      BuildContext context, {
      required SessionEntity session,
      required String salesInvoiceId,
      String? printFormat,
      bool noLetterhead,
      String? languageCode,
    });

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
       usbPrinter = null;

  const _ConfiguredPrinterSetup.usb({
    required UsbPrinterConfig printer,
    required this.selectedFormat,
  }) : interface = PrinterInterface.usb,
       thermalPrinter = null,
       usbPrinter = printer;

  final PrinterInterface interface;
  final ThermalPrinterConfig? thermalPrinter;
  final UsbPrinterConfig? usbPrinter;
  final ServerPrintFormatOption selectedFormat;
}

class _CachedPreparedInvoice {
  _CachedPreparedInvoice(this.invoice) : cachedAt = DateTime.now();

  final SalesInvoiceEntity invoice;
  final DateTime cachedAt;
}

class PrintActionCoordinator {
  static const Set<String> _narrowPaperDenseFormats = <String>{
    'sales invoice print',
    'sales auditing voucher',
    'pos si v3',
  };
  static const Duration _preparedInvoiceCacheLifetime = Duration(minutes: 2);

  PrintActionCoordinator({
    required SalesInvoicePdfService printService,
    FrappePrintCaptureService? printCaptureService,
    required ThermalReceiptService thermalReceiptService,
    required UsbReceiptService usbReceiptService,
    required SalesInvoicesController salesInvoicesController,
    SecureStorageService? storageService,
    SalesInvoicePrintOptionSelector selectPrintOption =
        showSalesInvoicePrintOptionsSheet,
    ServerPrintFormatSelector selectServerPrintFormat =
        showServerPrintFormatPickerSheet,
    ThermalPrinterSelector selectThermalPrinter =
        showThermalPrinterPickerSheet,
    UsbPrinterSelector selectUsbPrinter = showUsbPrinterPickerSheet,
    SalesInvoiceSessionLoader? loadSession,
    SalesInvoicePrintPreviewOpener openPrintPreview =
        showSalesInvoicePrintPreviewPage,
    Talker? logger,
  }) : _printService = printService,
       _printCaptureService = printCaptureService,
       _thermalReceiptService = thermalReceiptService,
       _usbReceiptService = usbReceiptService,
       _salesInvoicesController = salesInvoicesController,
       _storageService = storageService,
       _selectPrintOption = selectPrintOption,
       _selectServerPrintFormat = selectServerPrintFormat,
       _selectThermalPrinter = selectThermalPrinter,
       _selectUsbPrinter = selectUsbPrinter,
       _loadSession = loadSession,
       _openPrintPreview = openPrintPreview,
       _logger = logger;

  final SalesInvoicePdfService _printService;
  final FrappePrintCaptureService? _printCaptureService;
  final ThermalReceiptService _thermalReceiptService;
  final UsbReceiptService _usbReceiptService;
  final SalesInvoicesController _salesInvoicesController;
  final SecureStorageService? _storageService;
  final SalesInvoicePrintOptionSelector _selectPrintOption;
  final ServerPrintFormatSelector _selectServerPrintFormat;
  final ThermalPrinterSelector _selectThermalPrinter;
  final UsbPrinterSelector _selectUsbPrinter;
  final SalesInvoiceSessionLoader? _loadSession;
  final SalesInvoicePrintPreviewOpener _openPrintPreview;
  final Talker? _logger;
  final Map<String, _CachedPreparedInvoice> _preparedInvoiceCache =
      <String, _CachedPreparedInvoice>{};

  Future<void> printWithSavedSetup(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    _cachePreparedInvoice(invoice);
    if (_storageService == null) {
      await showPrintActions(context, invoice: invoice);
      return;
    }

    final _ConfiguredPrinterSetup? setup = await _resolveConfiguredPrinterSetup();
    if (!context.mounted) {
      return;
    }
    if (setup == null) {
      context.showAppInfo(
        'Open Printer Setup and choose a printer before printing.',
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
    final _ConfiguredPrinterSetup? setup = await _resolveConfiguredPrinterSetup();
    if (setup == null || !context.mounted) {
      return;
    }
    unawaited(
      _primeConfiguredSetup(
        context,
        invoice: invoice,
        setup: setup,
      ),
    );
  }

  Future<void> prepareSavedSetupForId(
    BuildContext context, {
    required String salesInvoiceId,
  }) async {
    if (_storageService == null) {
      return;
    }
    final _ConfiguredPrinterSetup? setup = await _resolveConfiguredPrinterSetup();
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
    unawaited(
      _primeConfiguredSetup(
        context,
        invoice: invoice,
        setup: setup,
      ),
    );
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
    final ThermalPrinterConfig? savedPrinter =
        await _thermalReceiptService.getSavedPrinter();
    final UsbPrinterConfig? savedUsbPrinter =
        await _usbReceiptService.getSavedPrinter();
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
      },
    );

    final SalesInvoicePrintOption? selectedOption =
        await _selectPrintOption(
          context,
          hasSavedThermalPrinter: savedPrinter != null,
          hasSavedUsbPrinter: savedUsbPrinter != null,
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

    final PrinterInterface? preferredInterface =
        await storageService.getPreferredPrinterInterface();
    final ThermalPrinterConfig? thermalPrinter =
        await _thermalReceiptService.getSavedPrinter();
    final UsbPrinterConfig? usbPrinter = await _usbReceiptService.getSavedPrinter();
    final PrinterInterface? configuredInterface = _pickConfiguredInterface(
      preferredInterface: preferredInterface,
      thermalPrinter: thermalPrinter,
      usbPrinter: usbPrinter,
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
  }) {
    if (preferredInterface == PrinterInterface.bluetooth &&
        thermalPrinter != null) {
      return PrinterInterface.bluetooth;
    }
    if (preferredInterface == PrinterInterface.usb && usbPrinter != null) {
      return PrinterInterface.usb;
    }
    if (thermalPrinter != null) {
      return PrinterInterface.bluetooth;
    }
    if (usbPrinter != null) {
      return PrinterInterface.usb;
    }
    return null;
  }

  Future<ServerPrintFormatOption> _resolveSavedServerPrintFormat({
    required Future<String?> Function() loadPreferredFormat,
    required ThermalPrinterPaperSize paperSize,
  }) async {
    final String normalizedPreferredFormat =
        (await loadPreferredFormat())?.trim() ?? '';
    final String loweredPreferredFormat = normalizedPreferredFormat.toLowerCase();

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

    final List<ServerPrintFormatOption> formats =
        await _printService.fetchServerPrintFormats();
    final ServerPrintFormatOption? thermalFriendlyFormat =
        _findFormatByName(formats, 'POS Receipt');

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

  ServerPrintFormatOption? _findFormatByName(
    List<ServerPrintFormatOption> formats,
    String name,
  ) {
    final String normalizedName = name.trim().toLowerCase();
    for (final ServerPrintFormatOption format in formats) {
      final String normalizedServerValue =
          (format.serverValue ?? '').trim().toLowerCase();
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
      return _printThermalServerReceipt(
        context: context,
        invoice: invoice,
        printer: setup.thermalPrinter!,
        selectedFormat: setup.selectedFormat,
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
    final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const PopScope(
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
                    child: Text('Loading invoice details for printing...'),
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

  Future<SalesInvoiceEntity?> _loadInvoiceSilently(String salesInvoiceId) async {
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
  }

  Future<ThermalPrinterPickerRefreshResult> _loadThermalPrinterPickerState({
    ThermalPrinterConfig? savedPrinter,
  }) async {
    final String? readyError =
        await _thermalReceiptService.ensureBluetoothReady(forDiscovery: true);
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
            ? 'No nearby Bluetooth printers were found. Make sure the printer is on and Bluetooth is enabled.'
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
            ? 'Unable to search Bluetooth printers right now. Make sure Bluetooth is on and try again.'
            : 'Nearby scan did not finish. Showing paired printers only.',
      );
    }
  }

  Future<String?> _handleServerPdfAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required _ServerPdfAction action,
  }) async {
    final List<ServerPrintFormatOption> printFormats =
        await _printService.fetchServerPrintFormats();
    if (!context.mounted) {
      return null;
    }

    final ServerPrintFormatOption? selectedFormat =
        await _selectServerPrintFormat(
          context,
          printFormats: printFormats,
        );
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
        message: 'Preparing the PDF file for sharing...',
        operation: () => _printService.shareServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      );
    } else {
      errorMessage = await _runWithPrintLoadingDialog(
        context,
        message: 'Preparing the PDF and sending it to the printer...',
        operation: () => _printService.printServerPdf(
          invoice,
          printFormat: selectedFormat.serverValue,
        ),
      );
    }
    if (errorMessage == null) {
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

  Future<String?> _handleWebViewPreviewAction(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
  }) async {
    final SessionEntity? session = await _loadSession?.call();
    if (!context.mounted) {
      return null;
    }
    if (session == null) {
      return 'Sign in again to open the print preview.';
    }

    final List<ServerPrintFormatOption> printFormats =
        await _printService.fetchServerPrintFormats();
    if (!context.mounted) {
      return null;
    }

    final ServerPrintFormatOption? selectedFormat =
        await _selectServerPrintFormat(
          context,
          printFormats: printFormats,
          title: 'Choose Print Preview Format',
          description: 'Open the selected server print format inside the app.',
        );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    final String languageCode =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return _openPrintPreview(
      context,
      session: session,
      salesInvoiceId: invoice.id,
      printFormat: selectedFormat.serverValue,
      noLetterhead: false,
      languageCode: languageCode,
    );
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

    final ServerPrintFormatOption? selectedFormat =
        await _selectReceiptServerPrintFormat(
          context,
          title: 'Choose Thermal Receipt Format',
          description:
              'Only server-allowed receipt formats are shown for this Bluetooth printer.',
          loadPreferredFormat: _thermalReceiptService.getPreferredPrintFormat,
          savePreferredFormat: _thermalReceiptService.savePreferredPrintFormat,
        );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    return _printThermalServerReceipt(
      context: context,
      invoice: invoice,
      printer: printer,
      selectedFormat: selectedFormat,
    );
  }

  Future<String?> _printThermalServerReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required ThermalPrinterConfig printer,
    required ServerPrintFormatOption selectedFormat,
  }) async {
    return _runWithPrintLoadingDialog(
      context,
      message: 'Preparing the receipt and sending it to the Bluetooth printer...',
      operation: () async {
        final String formatName = selectedFormat.serverValue ?? 'Standard';
        final Future<String?> warmConnectionFuture = _thermalReceiptService
            .warmConnection(printer: printer);
        final Uint8List? capturedImage = await _tryLoadCapturedPreviewImage(
          context,
          invoice: invoice,
          paperSize: printer.paperSize,
          printFormat: selectedFormat.serverValue,
          stagePrefix: 'thermal',
        );
        final String? warmConnectionError = await warmConnectionFuture;
        if (warmConnectionError != null) {
          return warmConnectionError;
        }
        if (capturedImage != null) {
          final String? errorMessage = await _thermalReceiptService.printImageReceipt(
            imageBytes: capturedImage,
            printer: printer,
          );
          if (errorMessage == null) {
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'thermal_preview_capture_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.macAddress,
                'format': formatName,
              },
            );
          }
          return errorMessage;
        }

        try {
          final Uint8List pdfBytes = await _loadServerReceiptPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          );
          final String? errorMessage = await _thermalReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: printer,
          );
          if (errorMessage == null) {
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'thermal_server_pdf_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.macAddress,
                'format': formatName,
              },
            );
          }
          return errorMessage;
        } catch (error, stackTrace) {
          appTraceError(
            _logger,
            AppTraceDomain.print,
            stage: 'thermal_server_receipt_render_failed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printer.macAddress,
              'format': formatName,
            },
            error: error,
            stackTrace: stackTrace,
          );
          return 'Unable to prepare the selected thermal receipt format.';
        }
      },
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
    final ThermalPrinterConfig? savedPrinter =
        await _thermalReceiptService.getSavedPrinter();
    final _ThermalPrinterLookupResult lookupResult = _ThermalPrinterLookupResult(
      printers: _mergeThermalPrinters(
        const <ThermalPrinterDevice>[],
        savedPrinter: savedPrinter,
      ),
      helperMessage: savedPrinter == null
          ? 'Searching Bluetooth printers...'
          : 'Saved printer shown below. Refresh to search nearby printers.',
    );
    if (!context.mounted) {
      return null;
    }

    final ThermalPrinterConfig? selectedPrinter =
        await _selectThermalPrinter(
          context,
          printers: lookupResult.printers,
          savedPrinter: savedPrinter,
          helperMessage: lookupResult.helperMessage,
          onPair: (ThermalPrinterDevice printer) =>
              _thermalReceiptService.pairPrinter(printer.macAddress),
          onRefreshPrinters: () => _loadThermalPrinterPickerState(
            savedPrinter: savedPrinter,
          ),
          autoRefresh: true,
        );
    return selectedPrinter;
  }

  Future<ThermalPrinterConfig?> _ensureThermalPrinterSelected(
    BuildContext context,
  ) async {
    final ThermalPrinterConfig? savedPrinter =
        await _thermalReceiptService.getSavedPrinter();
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

    final List<ThermalPrinterDevice> ordered =
        merged.values.toList(growable: false)
          ..sort((ThermalPrinterDevice left, ThermalPrinterDevice right) {
            final bool leftIsSaved =
                savedPrinter != null && left.macAddress == savedPrinter.macAddress;
            final bool rightIsSaved =
                savedPrinter != null &&
                right.macAddress == savedPrinter.macAddress;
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

    final ServerPrintFormatOption? selectedFormat =
        await _selectReceiptServerPrintFormat(
          context,
          title: 'Choose USB Receipt Format',
          description:
              'Only server-allowed receipt formats are shown for this USB printer.',
          loadPreferredFormat: _usbReceiptService.getPreferredPrintFormat,
          savePreferredFormat: _usbReceiptService.savePreferredPrintFormat,
        );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }

    return _printUsbServerReceipt(
      context: context,
      invoice: invoice,
      printer: printerToUse,
      selectedFormat: selectedFormat,
    );
  }

  Future<String?> _printUsbServerReceipt({
    required BuildContext context,
    required SalesInvoiceEntity invoice,
    required UsbPrinterConfig printer,
    required ServerPrintFormatOption selectedFormat,
  }) async {
    return _runWithPrintLoadingDialog(
      context,
      message: 'Preparing the receipt and sending it to the USB printer...',
      operation: () async {
        final String formatName = selectedFormat.serverValue ?? 'Standard';
        final Future<String?> warmConnectionFuture = _usbReceiptService
            .warmConnection(printer: printer);
        final Uint8List? capturedImage = await _tryLoadCapturedPreviewImage(
          context,
          invoice: invoice,
          paperSize: printer.paperSize,
          printFormat: selectedFormat.serverValue,
          stagePrefix: 'usb',
        );
        final String? warmConnectionError = await warmConnectionFuture;
        if (warmConnectionError != null) {
          return warmConnectionError;
        }
        if (capturedImage != null) {
          final String? errorMessage = await _usbReceiptService.printImageReceipt(
            imageBytes: capturedImage,
            printer: printer,
          );
          if (errorMessage == null) {
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'usb_preview_capture_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.vendorProductKey,
                'format': formatName,
              },
            );
          }
          return errorMessage;
        }

        try {
          final Uint8List pdfBytes = await _loadServerReceiptPdf(
            invoice,
            printFormat: selectedFormat.serverValue,
          );
          final String? errorMessage = await _usbReceiptService.printPdfReceipt(
            pdfBytes: pdfBytes,
            printer: printer,
          );
          if (errorMessage == null) {
            appTraceInfo(
              _logger,
              AppTraceDomain.print,
              stage: 'usb_server_pdf_print_completed',
              details: <String, dynamic>{
                'invoiceId': invoice.id,
                'printer': printer.vendorProductKey,
                'format': formatName,
              },
            );
          }
          return errorMessage;
        } catch (error, stackTrace) {
          appTraceError(
            _logger,
            AppTraceDomain.print,
            stage: 'usb_server_receipt_render_failed',
            details: <String, dynamic>{
              'invoiceId': invoice.id,
              'printer': printer.vendorProductKey,
              'format': formatName,
            },
            error: error,
            stackTrace: stackTrace,
          );
          return 'Unable to prepare the selected USB receipt format.';
        }
      },
    );
  }

  Future<Uint8List> _loadServerReceiptPdf(
    SalesInvoiceEntity invoice, {
    required String? printFormat,
  }) {
    return _printService.fetchServerPdfBytes(
      invoice,
      printFormat: printFormat,
    );
  }

  Future<Uint8List?> _tryLoadCapturedPreviewImage(
    BuildContext context, {
    required SalesInvoiceEntity invoice,
    required ThermalPrinterPaperSize paperSize,
    required String? printFormat,
    required String stagePrefix,
  }) async {
    final FrappePrintCaptureService? captureService = _printCaptureService;
    if (captureService == null) {
      return null;
    }

    final SessionEntity? session = await _loadSession?.call();
    if (session == null) {
      return null;
    }
    if (!context.mounted) {
      return null;
    }

    final String languageCode =
        Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

    try {
      return await captureService.capturePrintPreview(
        session: session,
        doctype: 'Sales Invoice',
        documentName: invoice.id,
        paperSize: paperSize,
        printFormat: printFormat,
        noLetterhead: false,
        languageCode: languageCode,
      );
    } catch (error, stackTrace) {
      appTraceWarning(
        _logger,
        AppTraceDomain.print,
        stage: '${stagePrefix}_preview_capture_failed',
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'format': printFormat ?? 'Standard',
        },
      );
      appTraceError(
        _logger,
        AppTraceDomain.print,
        stage: '${stagePrefix}_preview_capture_failed_exception',
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'format': printFormat ?? 'Standard',
        },
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> _primeConfiguredSetup(
    BuildContext context, {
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

      final FrappePrintCaptureService? captureService = _printCaptureService;
      final SessionEntity? session = await _loadSession?.call();
      if (captureService != null && session != null && context.mounted) {
        final ThermalPrinterPaperSize paperSize =
            setup.interface == PrinterInterface.bluetooth
                ? setup.thermalPrinter!.paperSize
                : setup.usbPrinter!.paperSize;
        final String languageCode =
            Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
        tasks.add(
          captureService
              .capturePrintPreview(
                session: session,
                doctype: 'Sales Invoice',
                documentName: invoice.id,
                paperSize: paperSize,
                printFormat: setup.selectedFormat.serverValue,
                noLetterhead: false,
                languageCode: languageCode,
              )
              .then((_) {}),
        );
      }

      await Future.wait(tasks, eagerError: false);
    } catch (_) {
      // Background preparation is a best-effort optimization.
    }
  }

  Future<ServerPrintFormatOption?> _selectReceiptServerPrintFormat(
    BuildContext context, {
    required String title,
    required String description,
    required Future<String?> Function() loadPreferredFormat,
    required Future<void> Function(String?) savePreferredFormat,
  }) async {
    final List<ServerPrintFormatOption> printFormats =
        await _printService.fetchServerPrintFormats();
    if (!context.mounted) {
      return null;
    }
    final String? selectedServerValue = await loadPreferredFormat();
    if (!context.mounted) {
      return null;
    }
    final ServerPrintFormatOption? selectedFormat =
        await _selectServerPrintFormat(
          context,
          printFormats: printFormats,
          title: title,
          description: description,
          selectedServerValue: selectedServerValue,
        );
    if (!context.mounted || selectedFormat == null) {
      return null;
    }
    await savePreferredFormat(selectedFormat.serverValue);
    return selectedFormat;
  }

  Future<UsbPrinterConfig?> _selectUsbPrinterOnly(BuildContext context) async {
    final String? readyError = await _usbReceiptService.ensureUsbReady();
    if (readyError != null) {
      return null;
    }

    final UsbPrinterConfig? savedPrinter =
        await _usbReceiptService.getSavedPrinter();
    final List<UsbPrinterDevice> discoveredPrinters =
        await _usbReceiptService.discoverUsbPrinters();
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
    final UsbPrinterConfig? savedPrinter = await _usbReceiptService.getSavedPrinter();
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
      details: <String, dynamic>{
        'printer': selectedPrinter.vendorProductKey,
      },
    );
    return selectedPrinter;
  }

  Future<String?> _handleChooseUsbPrinter(BuildContext context) async {
    final String? readyError = await _usbReceiptService.ensureUsbReady();
    if (readyError != null) {
      return readyError;
    }

    final UsbPrinterConfig? savedPrinter = await _usbReceiptService.getSavedPrinter();
    final List<UsbPrinterDevice> discoveredPrinters =
        await _usbReceiptService.discoverUsbPrinters();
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
      details: <String, dynamic>{
        'printer': selectedPrinter.vendorProductKey,
      },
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
    if (selectedOption == SalesInvoicePrintOption.browserPrint) {
      return _handleWebViewPreviewAction(context, invoice: invoice);
    }
    if (selectedOption == SalesInvoicePrintOption.sharePdf) {
      return _handleServerPdfAction(
        context,
        invoice: invoice,
        action: _ServerPdfAction.share,
      );
    }
    if (selectedOption == SalesInvoicePrintOption.thermalReceipt) {
      return _handleThermalReceiptAction(
        context,
        invoice: invoice,
      );
    }
    if (selectedOption == SalesInvoicePrintOption.chooseThermalPrinter) {
      return _handleChooseThermalPrinter(context);
    }
    if (selectedOption == SalesInvoicePrintOption.usbReceipt) {
      return _handleUsbReceiptAction(
        context,
        invoice: invoice,
      );
    }
    return _handleChooseUsbPrinter(context);
  }

  void _showRetryablePrintError(
    BuildContext context, {
    required String message,
    required Future<String?> Function() onRetry,
  }) {
    context.showAppRetryError(
      message,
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
