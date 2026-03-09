import 'package:intl/intl.dart';

class NumberDisplay {
  NumberDisplay._();

  static final NumberFormat _integerFormat = NumberFormat('#,##0');
  static final NumberFormat _amountFormat = NumberFormat('#,##0.00');
  static final NumberFormat _compactDecimalFormat = NumberFormat('#,##0.##');

  static String integer(num? value) {
    if (value == null) {
      return '-';
    }
    return _integerFormat.format(value);
  }

  static String amount(num? value) {
    if (value == null) {
      return '-';
    }
    return _amountFormat.format(value);
  }

  static String decimal(num? value) {
    if (value == null) {
      return '-';
    }
    return _compactDecimalFormat.format(value);
  }
}
