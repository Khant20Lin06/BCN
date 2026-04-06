import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/printing/frappe_print_view_page.dart';

void main() {
  group('buildFrappePrintViewUri', () {
    test('builds a printview URL with the expected query parameters', () {
      final Uri uri = buildFrappePrintViewUri(
        baseUrl: 'https://bcn-mobile.s.frappe.cloud',
        doctype: 'Sales Invoice',
        documentName: 'ACC-SINV-2026-00275',
        printFormat: 'POS SI V3',
        noLetterhead: true,
        languageCode: 'en',
      );

      expect(uri.path, '/printview');
      expect(uri.queryParameters['doctype'], 'Sales Invoice');
      expect(uri.queryParameters['name'], 'ACC-SINV-2026-00275');
      expect(uri.queryParameters['trigger_print'], '0');
      expect(uri.queryParameters['format'], 'POS SI V3');
      expect(uri.queryParameters['no_letterhead'], '1');
      expect(uri.queryParameters['letterhead'], 'No Letterhead');
      expect(uri.queryParameters['settings'], '[]');
      expect(uri.queryParameters['_lang'], 'en');
    });
  });

  group('parseCookieHeader', () {
    test('parses cookie header pairs into a map', () {
      final Map<String, String> cookies = parseCookieHeader(
        'sid=testsid; full_name=Khant%20Lin; system_user=yes',
      );

      expect(cookies['sid'], 'testsid');
      expect(cookies['full_name'], 'Khant%20Lin');
      expect(cookies['system_user'], 'yes');
    });
  });
}
