import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/core/printing/sales_invoice_pdf_service.dart';

class _MockFrappeApiClient extends Mock implements FrappeApiClient {}

void main() {
  late _MockFrappeApiClient apiClient;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(Duration.zero);
  });

  setUp(() {
    apiClient = _MockFrappeApiClient();
  });

  group('SalesInvoicePdfService.fetchServerPrintFormats', () {
    test('prefers the server allowed-format list when it is available', () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.www.printview.get_print_format_list',
          queryParameters: any(named: 'queryParameters'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'message': <String>['POS Compact', 'Thermal Clear'],
        },
      );

      final SalesInvoicePdfService service = SalesInvoicePdfService(apiClient);
      final List<ServerPrintFormatOption> formats =
          await service.fetchServerPrintFormats();

      expect(
        formats.map((ServerPrintFormatOption option) => option.label).toList(),
        <String>['Standard', 'POS Compact', 'Thermal Clear'],
      );
      verifyNever(
        () => apiClient.get(
          '/api/resource/Print Format',
          queryParameters: any(named: 'queryParameters'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      );
    });

    test('falls back to the Print Format doctype only when the allow-list lookup fails', () async {
      when(
        () => apiClient.get(
          '/api/method/frappe.www.printview.get_print_format_list',
          queryParameters: any(named: 'queryParameters'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenThrow(Exception('network error'));
      when(
        () => apiClient.get(
          '/api/resource/Print Format',
          queryParameters: any(named: 'queryParameters'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer(
        (_) async => <String, dynamic>{
          'data': <Map<String, String>>[
            <String, String>{'name': 'Fallback Thermal'},
          ],
        },
      );

      final SalesInvoicePdfService service = SalesInvoicePdfService(apiClient);
      final List<ServerPrintFormatOption> formats =
          await service.fetchServerPrintFormats();

      expect(
        formats.map((ServerPrintFormatOption option) => option.label).toList(),
        <String>['Standard', 'Fallback Thermal'],
      );
    });
  });
}
