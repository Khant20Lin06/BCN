import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/features/reports/data/datasources/frappe_report_remote_ds.dart';

void main() {
  group('FrappeReportRemoteDataSource.selectRunReportPayload', () {
    test('prefers root report payload when top-level message is plain text', () {
      final Map<String, dynamic> response = <String, dynamic>{
        'message': '<span>Please select Account.</span>',
        'columns': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'Account', 'fieldname': 'account'},
        ],
        'result': <List<dynamic>>[
          <dynamic>['1110 - Cash - BT'],
        ],
      };

      final dynamic payload = FrappeReportRemoteDataSource
          .selectRunReportPayload(response);

      expect(payload, same(response));
    });

    test('uses nested message payload when message contains report data', () {
      final Map<String, dynamic> nestedPayload = <String, dynamic>{
        'columns': <Map<String, dynamic>>[
          <String, dynamic>{'label': 'Debit', 'fieldname': 'debit'},
        ],
        'result': <List<dynamic>>[
          <dynamic>[7400],
        ],
      };
      final Map<String, dynamic> response = <String, dynamic>{
        'message': nestedPayload,
      };

      final dynamic payload = FrappeReportRemoteDataSource
          .selectRunReportPayload(response);

      expect(payload, same(nestedPayload));
    });
  });
}
