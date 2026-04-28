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
  SalesInvoicePdfService(this._apiClient, {this.logger});

  static const String _salesInvoiceDoctype = 'Sales Invoice';
  static const Duration _printFormatCacheLifetime = Duration(minutes: 5);
  static const Duration _pdfCacheLifetime = Duration(seconds: 90);
  static const int _maxCachedPdfDocuments = 2;
  static const Duration _printFormatTimeout = Duration(seconds: 20);
  static const Duration _pdfTimeout = Duration(seconds: 45);

  final FrappeApiClient _apiClient;
  final Talker? logger;
  final Map<String, _CachedPrintFormats> _printFormatCache =
      <String, _CachedPrintFormats>{};
  final LinkedHashMap<String, _CachedPdfDocument> _pdfCache =
      LinkedHashMap<String, _CachedPdfDocument>();

  Future<List<ServerPrintFormatOption>> fetchServerPrintFormats({
    String doctype = 'Sales Invoice',
  }) async {
    final String normalizedDoctype = _normalizeDoctype(doctype);
    final _CachedPrintFormats? cachedFormats =
        _printFormatCache[normalizedDoctype];
    if (cachedFormats != null &&
        _isFresh(cachedFormats.capturedAt, _printFormatCacheLifetime)) {
      return cachedFormats.formats;
    }

    final LinkedHashSet<String> allowedFormats = LinkedHashSet<String>();
    final LinkedHashSet<String> fallbackFormats = LinkedHashSet<String>();
    bool loadedAllowedFormatList = false;

    try {
      final Map<String, dynamic> response = await _apiClient.get(
        '/api/method/frappe.www.printview.get_print_format_list',
        queryParameters: <String, dynamic>{'doctype': normalizedDoctype},
        receiveTimeout: _printFormatTimeout,
      );
      loadedAllowedFormatList = true;
      _collectPrintFormatNames(response['message'], allowedFormats);
    } catch (error, stackTrace) {
      appTraceWarning(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_printview_failed',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': normalizedDoctype},
      );
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: 'server_print_formats_printview_failed_exception',
        scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
        details: <String, dynamic>{'doctype': normalizedDoctype},
        error: error,
        stackTrace: stackTrace,
      );
    }

    if (!loadedAllowedFormatList) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/resource/Print Format',
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(<String>['name']),
            'filters': jsonEncode(<List<dynamic>>[
              <dynamic>['Print Format', 'doc_type', '=', normalizedDoctype],
              <dynamic>['Print Format', 'disabled', '=', 0],
            ]),
            'order_by': 'name asc',
            'limit_page_length': 200,
          },
          receiveTimeout: _printFormatTimeout,
        );
        _collectPrintFormatNames(response['data'], fallbackFormats);
      } catch (error, stackTrace) {
        appTraceWarning(
          logger,
          AppTraceDomain.print,
          stage: 'server_print_formats_doctype_failed',
          scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
          details: <String, dynamic>{'doctype': normalizedDoctype},
        );
        appTraceError(
          logger,
          AppTraceDomain.print,
          stage: 'server_print_formats_doctype_failed_exception',
          scope: 'SalesInvoicePdfService.fetchServerPrintFormats',
          details: <String, dynamic>{'doctype': normalizedDoctype},
          error: error,
          stackTrace: stackTrace,
        );
      }
    }

    final LinkedHashSet<String> visibleFormats = loadedAllowedFormatList
        ? allowedFormats
        : fallbackFormats;
    final List<String> sortedFormats = visibleFormats.toList(growable: false)
      ..sort(
        (String left, String right) =>
            left.toLowerCase().compareTo(right.toLowerCase()),
      );

    final List<ServerPrintFormatOption> formats = _buildPrintFormatOptions(
      sortedFormats,
    );
    _printFormatCache[normalizedDoctype] = _CachedPrintFormats(
      formats: List<ServerPrintFormatOption>.unmodifiable(formats),
      capturedAt: DateTime.now(),
    );
    return formats;
  }

  Future<String?> printServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    return _performPdfClientAction(
      invoice: invoice,
      printFormat: printFormat,
      traceStage: 'server_pdf_preview_failed',
      traceScope: 'SalesInvoicePdfService.printServerPdf',
      failureMessage: 'Unable to load the server PDF.',
      perform: (Uint8List pdfBytes, String filename) {
        return Printing.layoutPdf(
          name: filename,
          onLayout: (PdfPageFormat _) async => pdfBytes,
        );
      },
    );
  }

  Future<String?> shareServerPdf(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    return _performPdfClientAction(
      invoice: invoice,
      printFormat: printFormat,
      traceStage: 'server_pdf_share_failed',
      traceScope: 'SalesInvoicePdfService.shareServerPdf',
      failureMessage: 'Unable to share the server PDF.',
      perform: (Uint8List pdfBytes, String filename) {
        return Printing.sharePdf(bytes: pdfBytes, filename: filename);
      },
    );
  }

  Future<Uint8List> fetchServerPdfBytes(
    SalesInvoiceEntity invoice, {
    String? printFormat,
  }) async {
    final String normalizedPrintFormat = (printFormat ?? '').trim();
    final String cacheKey = '${invoice.id}|$normalizedPrintFormat';
    final Uint8List? cachedPdf = _readFreshCachedPdf(cacheKey);
    if (cachedPdf != null) {
      return cachedPdf;
    }

    final Response<dynamic> response = await _apiClient.getRaw(
      '/api/method/frappe.utils.print_format.download_pdf',
      queryParameters: <String, dynamic>{
        'doctype': _salesInvoiceDoctype,
        'name': invoice.id,
        'no_letterhead': '0',
        if (normalizedPrintFormat.isNotEmpty) 'format': normalizedPrintFormat,
      },
      options: Options(
        responseType: ResponseType.bytes,
        headers: <String, String>{'Accept': 'application/pdf'},
      ),
      receiveTimeout: _pdfTimeout,
    );

    final Uint8List pdfBytes = _decodePdfBytes(response.data);
    if (!_looksLikePdfResponse(response, pdfBytes)) {
      throw StateError('Server did not return a PDF document.');
    }

    _storeCachedPdf(cacheKey, pdfBytes);
    return pdfBytes;
  }

  void clearCachedPdf({required String invoiceId}) {
    final String normalizedInvoiceId = invoiceId.trim();
    if (normalizedInvoiceId.isEmpty) {
      return;
    }
    _pdfCache.removeWhere(
      (String key, _CachedPdfDocument _) =>
          key.startsWith('$normalizedInvoiceId|'),
    );
  }

  Future<String?> _performPdfClientAction({
    required SalesInvoiceEntity invoice,
    required String? printFormat,
    required String traceStage,
    required String traceScope,
    required String failureMessage,
    required Future<void> Function(Uint8List pdfBytes, String filename) perform,
  }) async {
    try {
      final Uint8List pdfBytes = await fetchServerPdfBytes(
        invoice,
        printFormat: printFormat,
      );
      await perform(pdfBytes, '${invoice.id}.pdf');
      return null;
    } catch (error, stackTrace) {
      appTraceError(
        logger,
        AppTraceDomain.print,
        stage: traceStage,
        scope: traceScope,
        details: <String, dynamic>{
          'invoiceId': invoice.id,
          'printFormat': printFormat,
        },
        error: error,
        stackTrace: stackTrace,
      );
      return failureMessage;
    }
  }

  void _collectPrintFormatNames(dynamic payload, LinkedHashSet<String> target) {
    if (payload is List<dynamic>) {
      for (final dynamic entry in payload) {
        final String? formatName = _extractPrintableFormatName(entry);
        if (formatName != null) {
          target.add(formatName);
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

  List<ServerPrintFormatOption> _buildPrintFormatOptions(
    Iterable<String> formatNames,
  ) {
    return <ServerPrintFormatOption>[
      const ServerPrintFormatOption.standard(),
      ...formatNames.map(
        (String formatName) =>
            ServerPrintFormatOption(label: formatName, serverValue: formatName),
      ),
    ];
  }

  Uint8List _decodePdfBytes(dynamic data) {
    if (data is Uint8List) {
      return data;
    }
    if (data is List<int>) {
      return Uint8List.fromList(data);
    }
    if (data is List<dynamic>) {
      return Uint8List.fromList(data.cast<int>());
    }
    throw StateError('Unexpected PDF response type: ${data.runtimeType}');
  }

  bool _looksLikePdfResponse(Response<dynamic> response, Uint8List pdfBytes) {
    final String contentType =
        response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
    final bool looksLikePdf =
        pdfBytes.length >= 4 &&
        pdfBytes[0] == 0x25 &&
        pdfBytes[1] == 0x50 &&
        pdfBytes[2] == 0x44 &&
        pdfBytes[3] == 0x46;
    return contentType.contains('pdf') || looksLikePdf;
  }

  String? _extractPrintableFormatName(dynamic entry) {
    if (entry is String) {
      return _normalizePrintableFormatName(entry);
    }
    if (entry is Map) {
      return _firstPrintableFormatName(<dynamic>[
        entry['name'],
        entry['format'],
        entry['print_format'],
      ]);
    }
    return null;
  }

  String? _firstPrintableFormatName(Iterable<dynamic> candidates) {
    for (final dynamic candidate in candidates) {
      final String? formatName = candidate is String
          ? _normalizePrintableFormatName(candidate)
          : null;
      if (formatName != null) {
        return formatName;
      }
    }
    return null;
  }

  String? _normalizePrintableFormatName(String rawValue) {
    final String normalized = rawValue.trim();
    if (normalized.isEmpty || normalized.toLowerCase() == 'standard') {
      return null;
    }
    return normalized;
  }

  String _normalizeDoctype(String doctype) {
    final String normalized = doctype.trim();
    return normalized.isEmpty ? _salesInvoiceDoctype : normalized;
  }

  Uint8List? _readFreshCachedPdf(String cacheKey) {
    _prunePdfCache();
    final _CachedPdfDocument? cachedPdf = _pdfCache.remove(cacheKey);
    if (cachedPdf == null) {
      return null;
    }
    if (!_isFresh(cachedPdf.capturedAt, _pdfCacheLifetime)) {
      return null;
    }
    _pdfCache[cacheKey] = cachedPdf;
    return cachedPdf.bytes;
  }

  void _storeCachedPdf(String cacheKey, Uint8List pdfBytes) {
    _prunePdfCache();
    _pdfCache.remove(cacheKey);
    _pdfCache[cacheKey] = _CachedPdfDocument(
      bytes: pdfBytes,
      capturedAt: DateTime.now(),
    );
    while (_pdfCache.length > _maxCachedPdfDocuments) {
      _pdfCache.remove(_pdfCache.keys.first);
    }
  }

  void _prunePdfCache() {
    final DateTime now = DateTime.now();
    final List<String> expiredKeys = _pdfCache.entries
        .where(
          (MapEntry<String, _CachedPdfDocument> entry) =>
              now.difference(entry.value.capturedAt) >= _pdfCacheLifetime,
        )
        .map((MapEntry<String, _CachedPdfDocument> entry) => entry.key)
        .toList(growable: false);
    for (final String key in expiredKeys) {
      _pdfCache.remove(key);
    }
  }

  bool _isFresh(DateTime? capturedAt, Duration lifetime) {
    if (capturedAt == null) {
      return false;
    }
    return DateTime.now().difference(capturedAt) < lifetime;
  }
}

class _CachedPrintFormats {
  const _CachedPrintFormats({required this.formats, required this.capturedAt});

  final List<ServerPrintFormatOption> formats;
  final DateTime capturedAt;
}

class _CachedPdfDocument {
  const _CachedPdfDocument({required this.bytes, required this.capturedAt});

  final Uint8List bytes;
  final DateTime capturedAt;
}
