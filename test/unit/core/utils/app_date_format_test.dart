import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/utils/app_date_format.dart';

void main() {
  tearDown(() {
    AppDateFormat.reset();
  });

  test('keeps display format fixed to yyyy-mm-dd', () {
    AppDateFormat.updateDisplayFormat('dd/mm/yyyy');

    expect(AppDateFormat.currentFrappeDateFormat, 'yyyy-mm-dd');
    expect(
      AppDateFormat.formatDisplayDate(DateTime(2026, 4, 9)),
      '2026-04-09',
    );
  });

  test('still parses legacy input formats before converting to server date', () {
    AppDateFormat.updateDisplayFormat('dd-mm-yyyy');

    expect(
      AppDateFormat.toServerDateString('09-04-2026'),
      '2026-04-09',
    );
    expect(
      AppDateFormat.toServerDateString('09/04/2026'),
      '2026-04-09',
    );
  });
}
