import 'dart:collection';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../features/sales_invoices/domain/entities/sales_invoice_entity.dart';
import '../../features/sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../logging/app_logger.dart';
import '../logging/app_trace.dart';
import '../network/frappe_api_client.dart';

final salesInvoicePdfServiceProvider = Provider<SalesInvoicePdfService>((
  Ref ref,
) {
  return SalesInvoicePdfService(
    ref.read(salesInvoicesApiClientProvider),
    logger: ref.read(appLoggerProvider),
  );
});

class ServerPrintFormatOption {
  const ServerPrintFormatOption({required this.label, this.serverValue});

  const ServerPrintFormatOption.standard()
    : label = 'Standard',
      serverValue = null;

  final String label;
  final String? serverValue;
}

class SalesInvoicePdfService {
  const SalesInvoicePdfService(this._apiClient, {this.logger});

  final FrappeApiClient _apiClient;
  final Talker? logger;

  Future<List<ServerPrintFormatOption>> fetchServerPrintFormats({
    String doctype = 'Sales Invoice',
  }) async {
    final LinkedHashSet<String> discoveredFormats = LinkedHashSet<String>();

    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '/api/method/frappe.www.printview.get_print_format_list',
        queryParameters: <String, dynamic>{'doctype': doctype},
        receiveTimeout: const Duration(seconds: 20),
      );
      _collectPrintFormatNames(response['message'], discoveredFormats);
    } catch (error, stackTrace) {
      appTraceWarning(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_printview_failed',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': doctype},
      );
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_printview_failed_exception',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': doctype},
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '/api/resource/Print Format',
        queryParameters: <String, dynamic>{
          'fields': jsonEncode(<String>['name']),
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Print Format', 'doc_type', '=', doctype],
            <dynamic>['Print Format', 'disabled', '=', 0],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 200,
        },
        receiveTimeout: const Duration(seconds: 20),
      );
      _collectPrintFormatNames(response['data'], discoveredFormats);
    } catch (error, stackTrace) {
      appTraceWarning(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_doctype_failed',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': doctype},
      );
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_doctype_failed_exception',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': doctype},
        error: error,
        stackTrace: stackTrace,
      );
    }

    final List<String> sortedFormats = discoveredFormats.toList(growable: false)
      ..sort((String left, String right) => left.toLowerCase().compareTo(
        right.toLowerCase(),
      ));

    return <ServerPrintFormatOption>[
      const ServerPrintFormatOption.standard(),
      ...sortedFormats.map(
        (String formatName) => ServerPrintFormatOption(
          label: formatName,
          serverValue: formatName,
        ),
      ),
    ];
  }

  Future<String?> printServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    try {
      final Uint8List pdfBytes = await fetchServerPdfBytes(
        invoice,
        printFormat: printFormat,
      );
      await Printing.layoutPdf(
        name: '${invoice.id}.pdf',
        onLayout: (PdfPageFormat _) async => pdfBytes,
      );
      return null;
    } catch (error, stackTrace) {
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: 'server_pdf_preview_failed',
        scope: 'SalesInvoicePdfService.printServerPdf',
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'printFormat': printFormat,
        },
        error: error,
        stackTrace: stackTrace,
      );
      return 'Unable to load the server PDF.';
    }
  }

  Future<String?> shareServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    try {
      final Uint8List pdfBytes = await fetchServerPdfBytes(
        invoice,
        printFormat: printFormat,
      );
      await Printing.sharePdf(bytes: pdfBytes, filename: '${invoice.id}.pdf');
      return null;
    } catch (error, stackTrace) {
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: 'server_pdf_share_failed',
        scope: 'SalesInvoicePdfService.shareServerPdf',
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'printFormat': printFormat,
        },
        error: error,
        stackTrace: stackTrace,
      );
      return 'Unable to share the server PDF.';
    }
  }

  Future<Uint8List> fetchServerPdfBytes(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    final String normalizedPrintFormat = (printFormat ?? '').trim();
    final Response<dynamic> response = await _apiClient.getRaw(
      '/api/method/frappe.utils.print_format.download_pdf',
      queryParameters: <String, dynamic>{
        'doctype': 'Sales Invoice',
        'name': invoice.id,
        'no_letterhead': '0',
        if (normalizedPrintFormat.isNotEmpty) 'format': normalizedPrintFormat,
      },
      options: Options(
        responseType: ResponseType.bytes,
        headers: <String, String>{'Accept': 'application/pdf'},
      ),
      receiveTimeout: const Duration(seconds: 45),
    );

    final dynamic data = response.data;
    final Uint8List pdfBytes;
    if (data is Uint8List) {
      pdfBytes = data;
    } else if (data is List<int>) {
      pdfBytes = Uint8List.fromList(data);
    } else if (data is List<dynamic>) {
      pdfBytes = Uint8List.fromList(data.cast<int>());
    } else {
      throw StateError('Unexpected PDF response type: ${data.runtimeType}');
    }

    final String contentType =
        response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
    final bool looksLikePdf =
        pdfBytes.length >= 4 &&
        pdfBytes[0] == 0x25 &&
        pdfBytes[1] == 0x50 &&
        pdfBytes[2] == 0x44 &&
        pdfBytes[3] == 0x46;
    if (!contentType.contains('pdf') && !looksLikePdf) {
      throw StateError('Server did not return a PDF document.');
    }

    return pdfBytes;
  }

  void _collectPrintFormatNames(
    dynamic payload,
    LinkedHashSet<String> target,
  ) {
    if (payload is List<dynamic>) {
      for (final dynamic entry in payload) {
        if (entry is String) {
          final String normalized = entry.trim();
          if (normalized.isNotEmpty && normalized.toLowerCase() != 'standard') {
            target.add(normalized);
          }
          continue;
        }
        if (entry is Map) {
          final String normalized =
              (entry['name'] as String? ??
                      entry['format'] as String? ??
                      entry['print_format'] as String? ??
                      '')
                  .trim();
          if (normalized.isNotEmpty && normalized.toLowerCase() != 'standard') {
            target.add(normalized);
          }
        }
      }
      return;
    }

    if (payload is Map) {
      _collectPrintFormatNames(payload['message'], target);
      _collectPrintFormatNames(payload['data'], target);
      _collectPrintFormatNames(payload['print_formats'], target);
    }
  }
}
