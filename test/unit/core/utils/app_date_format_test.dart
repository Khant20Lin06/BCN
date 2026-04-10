import 'package:flutter_test/flutter_test.dart';

import 'package:frappe_mobile_item_app/core/utils/app_date_format.dart';

void main() {
  tearDown(() {
    AppDateFormat.reset();
  });

  test('keeps dd/mm/yyyy as the app-wide display format', () {
    AppDateFormat.updateDisplayFormat('yyyy-mm-dd');

    expect(AppDateFormat.currentFrappeDateFormat, 'dd/mm/yyyy');
    expect(
      AppDateFormat.formatDisplayDate(DateTime(2026, 4, 9)),
      '09/04/2026',
    );
  });

  test('still falls back to dd/mm/yyyy when a different format is requested', () {
    AppDateFormat.updateDisplayFormat('date-format');

    expect(AppDateFormat.currentFrappeDateFormat, 'dd/mm/yyyy');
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
