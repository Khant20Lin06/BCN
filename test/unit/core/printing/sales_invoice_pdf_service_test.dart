import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:frappe_mobile_item_app/core/network/frappe_api_client.dart';
import 'package:frappe_mobile_item_app/features/sales_invoices/domain/entities/sales_invoice_entity.dart';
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

  SalesInvoiceEntity buildInvoice(String id) {
    return SalesInvoiceEntity(
      id: id,
      docstatus: 1,
      customer: 'CUST-0001',
      postingDate: DateTime(2026, 4, 25),
      currency: 'MMK',
      priceList: 'Standard Selling',
      sourceWarehouse: 'Stores - BT',
      updateStock: true,
      isPos: true,
      paymentMode: 'Cash',
      paymentAmount: 1500,
      grandTotal: 1500,
      status: 'Paid',
      isReturn: false,
      items: const <SalesInvoiceLineEntity>[
        SalesInvoiceLineEntity(itemCode: 'ITEM-001', qty: 1, rate: 1500),
      ],
    );
  }

  Response<Uint8List> buildPdfResponse(List<int> bytes) {
    return Response<Uint8List>(
      data: Uint8List.fromList(<int>[0x25, 0x50, 0x44, 0x46, ...bytes]),
      requestOptions: RequestOptions(
        path: '/api/method/frappe.utils.print_format.download_pdf',
      ),
      headers: Headers.fromMap(<String, List<String>>{
        Headers.contentTypeHeader: <String>['application/pdf'],
      }),
    );
  }

  group('SalesInvoicePdfService.fetchServerPrintFormats', () {
    test(
      'prefers the server allowed-format list when it is available',
      () async {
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

        final SalesInvoicePdfService service = SalesInvoicePdfService(
          apiClient,
        );
        final List<ServerPrintFormatOption> formats = await service
            .fetchServerPrintFormats();

        expect(
          formats
              .map((ServerPrintFormatOption option) => option.label)
              .toList(),
          <String>['Standard', 'POS Compact', 'Thermal Clear'],
        );
        verifyNever(
          () => apiClient.get(
            '/api/resource/Print Format',
            queryParameters: any(named: 'queryParameters'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        );
      },
    );

    test(
      'falls back to the Print Format doctype only when the allow-list lookup fails',
      () async {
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

        final SalesInvoicePdfService service = SalesInvoicePdfService(
          apiClient,
        );
        final List<ServerPrintFormatOption> formats = await service
            .fetchServerPrintFormats();

        expect(
          formats
              .map((ServerPrintFormatOption option) => option.label)
              .toList(),
          <String>['Standard', 'Fallback Thermal'],
        );
      },
    );
  });

  group('SalesInvoicePdfService.fetchServerPdfBytes', () {
    test(
      'reuses fresh cached PDFs and evicts the oldest entry beyond the cap',
      () async {
        final SalesInvoiceEntity invoice1 = buildInvoice('ACC-SINV-2026-0001');
        final SalesInvoiceEntity invoice2 = buildInvoice('ACC-SINV-2026-0002');
        final SalesInvoiceEntity invoice3 = buildInvoice('ACC-SINV-2026-0003');

        when(
          () => apiClient.getRaw(
            '/api/method/frappe.utils.print_format.download_pdf',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).thenAnswer((Invocation invocation) async {
          final Map<String, dynamic> queryParameters =
              invocation.namedArguments[#queryParameters]!
                  as Map<String, dynamic>;
          final String invoiceId = queryParameters['name'] as String;
          return switch (invoiceId) {
            'ACC-SINV-2026-0001' => buildPdfResponse(<int>[1]),
            'ACC-SINV-2026-0002' => buildPdfResponse(<int>[2]),
            'ACC-SINV-2026-0003' => buildPdfResponse(<int>[3]),
            _ => buildPdfResponse(<int>[9]),
          };
        });

        final SalesInvoicePdfService service = SalesInvoicePdfService(
          apiClient,
        );

        final Uint8List invoice1First = await service.fetchServerPdfBytes(
          invoice1,
        );
        final Uint8List invoice1Second = await service.fetchServerPdfBytes(
          invoice1,
        );
        final Uint8List invoice2Bytes = await service.fetchServerPdfBytes(
          invoice2,
        );
        final Uint8List invoice3Bytes = await service.fetchServerPdfBytes(
          invoice3,
        );
        final Uint8List invoice2Again = await service.fetchServerPdfBytes(
          invoice2,
        );
        final Uint8List invoice1AfterEviction = await service
            .fetchServerPdfBytes(invoice1);

        expect(invoice1First, same(invoice1Second));
        expect(invoice2Bytes, same(invoice2Again));
        expect(invoice1AfterEviction, isNot(same(invoice1First)));
        expect(invoice3Bytes, isNotEmpty);

        verify(
          () => apiClient.getRaw(
            '/api/method/frappe.utils.print_format.download_pdf',
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
            receiveTimeout: any(named: 'receiveTimeout'),
          ),
        ).called(4);
      },
    );

    test('clears cached PDFs for a printed invoice', () async {
      final SalesInvoiceEntity invoice = buildInvoice('ACC-SINV-2026-0010');

      when(
        () => apiClient.getRaw(
          '/api/method/frappe.utils.print_format.download_pdf',
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).thenAnswer((_) async => buildPdfResponse(<int>[4]));

      final SalesInvoicePdfService service = SalesInvoicePdfService(apiClient);

      await service.fetchServerPdfBytes(invoice, printFormat: 'POS Receipt');
      service.clearCachedPdf(invoiceId: invoice.id);
      await service.fetchServerPdfBytes(invoice, printFormat: 'POS Receipt');

      verify(
        () => apiClient.getRaw(
          '/api/method/frappe.utils.print_format.download_pdf',
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
          receiveTimeout: any(named: 'receiveTimeout'),
        ),
      ).called(2);
    });
  });
}
