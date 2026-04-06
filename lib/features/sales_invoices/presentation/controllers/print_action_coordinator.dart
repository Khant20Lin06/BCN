import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/printing/app_receipt_models.dart';
import '../../../../core/printing/app_receipt_pdf_service.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/printing/frappe_print_view_page.dart';
import '../../../../core/printing/printing_option_sheets.dart';
import '../../../../core/printing/sales_invoice_receipt_mapper.dart';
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
    appReceiptPdfService: ref.read(appReceiptPdfServiceProvider),
    thermalReceiptService: ref.read(thermalReceiptServiceProvider),
    usbReceiptService: ref.read(usbReceiptServiceProvider),
    salesInvoicesController: ref.read(salesInvoicesControllerProvider.notifier),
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

class PrintActionCoordinator {
  const PrintActionCoordinator({
    required SalesInvoicePdfService printService,
    required AppReceiptPdfService appReceiptPdfService,
    required ThermalReceiptService thermalReceiptService,
    required UsbReceiptService usbReceiptService,
    required SalesInvoicesController salesInvoicesController,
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
       _appReceiptPdfService = appReceiptPdfService,
       _thermalReceiptService = thermalReceiptService,
       _usbReceiptService = usbReceiptService,
       _salesInvoicesController = salesInvoicesController,
       _selectPrintOption = selectPrintOption,
       _selectServerPrintFormat = selectServerPrintFormat,
       _selectThermalPrinter = selectThermalPrinter,
       _selectUsbPrinter = selectUsbPrinter,
       _loadSession = loadSession,
       _openPrintPreview = openPrintPreview,
       _logger = logger;

  final SalesInvoicePdfService _printService;
  final AppReceiptPdfService _appReceiptPdfService;
  final ThermalReceiptService _thermalReceiptService;
  final UsbReceiptService _usbReceiptService;
  final SalesInvoicesController _salesInvoicesController;
  final SalesInvoicePrintOptionSelector _selectPrintOption;
  final ServerPrintFormatSelector _selectServerPrintFormat;
  final ThermalPrinterSelector _selectThermalPrinter;
  final UsbPrinterSelector _selectUsbPrinter;
  final SalesInvoiceSessionLoader? _loadSession;
  final SalesInvoicePrintPreviewOpener _openPrintPreview;
  final Talker? _logger;
  static const SalesInvoiceReceiptMapper _receiptMapper =
      SalesInvoiceReceiptMapper();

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
    final SalesInvoiceEntity? invoice = await _loadInvoiceWithBlockingDialog(
      context,
      salesInvoiceId,
    );
    if (!context.mounted || invoice == null) {
      return;
    }
    await showPrintActions(context, invoice: invoice);
  }

  Future<SalesInvoiceEntity?> _loadInvoiceWithBlockingDialog(
    BuildContext context,
    String salesInvoiceId,
  ) async {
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
          onRetry: () => showPrintActionsForId(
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
      errorMessage = await _printService.shareServerPdf(
        invoice,
        printFormat: selectedFormat.serverValue,
      );
    } else {
      errorMessage = await _printService.printServerPdf(
        invoice,
        printFormat: selectedFormat.serverValue,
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
      stage: 'thermal_printer_selected',
      details: <String, dynamic>{
        'invoiceId': invoice.id,
        'printer': printer.macAddress,
      },
    );

    try {
      final Uint8List pdfBytes = await _buildAppReceiptPdf(
        invoice,
        paperSize: printer.paperSize,
      );
      if (!context.mounted) {
        return null;
      }
      final String? errorMessage = await _thermalReceiptService.printPdfReceipt(
        pdfBytes: pdfBytes,
        printer: printer,
      );
      if (errorMessage == null) {
        appTraceInfo(
          _logger,
          AppTraceDomain.print,
          stage: 'thermal_print_completed',
          details: <String, dynamic>{
            'invoiceId': invoice.id,
            'printer': printer.macAddress,
          },
        );
      }
      return errorMessage;
    } catch (error, stackTrace) {
      appTraceError(
        _logger,
        AppTraceDomain.print,
        stage: 'thermal_receipt_render_failed',
        details: <String, dynamic>{'invoiceId': invoice.id},
        error: error,
        stackTrace: stackTrace,
      );
      return 'Unable to prepare the thermal receipt.';
    }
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
    final UsbPrinterConfig? savedPrinter = await _usbReceiptService.getSavedPrinter();
    if (!context.mounted) {
      return null;
    }
    if (savedPrinter == null) {
      final String? chooserError = await _handleChooseUsbPrinter(context);
      if (chooserError != null) {
        return chooserError;
      }
    }

    final UsbPrinterConfig? printerToUse =
        await _usbReceiptService.getSavedPrinter();
    if (printerToUse == null) {
      appTraceWarning(
        _logger,
        AppTraceDomain.print,
        stage: 'usb_printer_missing',
      );
      return 'Choose a USB printer first.';
    }

    try {
      final Uint8List pdfBytes = await _buildAppReceiptPdf(
        invoice,
        paperSize: printerToUse.paperSize,
      );
      final String? errorMessage = await _usbReceiptService.printPdfReceipt(
        pdfBytes: pdfBytes,
        printer: printerToUse,
      );
      if (errorMessage == null) {
        appTraceInfo(
          _logger,
          AppTraceDomain.print,
          stage: 'usb_print_completed',
          details: <String, dynamic>{
            'invoiceId': invoice.id,
            'printer': printerToUse.vendorProductKey,
          },
        );
      }
      return errorMessage;
    } catch (error, stackTrace) {
      appTraceError(
        _logger,
        AppTraceDomain.print,
        stage: 'usb_receipt_render_failed',
        details: <String, dynamic>{'invoiceId': invoice.id},
        error: error,
        stackTrace: stackTrace,
      );
      return 'Unable to prepare the USB receipt.';
    }
  }

  Future<Uint8List> _buildAppReceiptPdf(
    SalesInvoiceEntity invoice, {
    required ThermalPrinterPaperSize paperSize,
  }) {
    final AppReceiptDocument receipt = _receiptMapper.map(invoice);
    return _appReceiptPdfService.buildReceiptPdf(
      receipt: receipt,
      paperSize: paperSize,
    );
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
