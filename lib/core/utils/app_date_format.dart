import 'package:intl/intl.dart';

import '../storage/secure_storage_service.dart';

class AppDateFormat {
  AppDateFormat._();

  static const String _defaultFrappeDateFormat = 'yyyy-mm-dd';
  static String _currentFrappeDateFormat = _defaultFrappeDateFormat;

  static String get currentFrappeDateFormat => _currentFrappeDateFormat;

  static Future<void> initialize(SecureStorageService storage) async {
    final String? savedFormat = await storage.getPreferredDateFormat();
    updateDisplayFormat(savedFormat);
  }

  static void updateDisplayFormat(String? rawFormat) {
    final String normalized = _normalizeFrappeFormat(rawFormat);
    _currentFrappeDateFormat = normalized;
  }

  static void reset() {
    _currentFrappeDateFormat = _defaultFrappeDateFormat;
  }

  static String formatDisplayDate(DateTime? value, {String fallback = ''}) {
    if (value == null) {
      return fallback;
    }
    return DateFormat(_toIntlDatePattern(_currentFrappeDateFormat)).format(
      value.toLocal(),
    );
  }

  static String formatDisplayDateTime(DateTime? value, {String fallback = ''}) {
    if (value == null) {
      return fallback;
    }
    final String date = formatDisplayDate(value, fallback: fallback);
    if (date.isEmpty || date == fallback) {
      return fallback;
    }
    return '$date ${DateFormat('HH:mm').format(value.toLocal())}';
  }

  static String formatServerDate(DateTime? value, {String fallback = ''}) {
    if (value == null) {
      return fallback;
    }
    return DateFormat('yyyy-MM-dd').format(value.toLocal());
  }

  static DateTime? parseFlexibleDate(String? raw) {
    final String normalized = (raw ?? '').trim();
    if (normalized.isEmpty) {
      return null;
    }

    final DateTime? isoParsed = DateTime.tryParse(normalized) ??
        DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
    if (isoParsed != null) {
      return isoParsed;
    }

    final List<String> patterns = <String>{
      _toIntlDatePattern(_currentFrappeDateFormat),
      'yyyy-MM-dd',
      'dd/MM/yyyy',
      'MM/dd/yyyy',
      'dd-MM-yyyy',
      'MM-dd-yyyy',
      'dd.MM.yyyy',
      'MM.dd.yyyy',
      'd/M/yy',
      'd-M-yy',
      'd.M.yy',
      'dd MMM, yyyy',
      'dd MMMM, yyyy',
      'MMM d, yyyy',
      'MMMM d, yyyy',
    }.toList(growable: false);

    for (final String pattern in patterns) {
      try {
        return DateFormat(pattern).parseStrict(normalized);
      } catch (_) {
        // Try next known pattern.
      }
    }
    return null;
  }

  static String toServerDateString(String raw, {String fallback = ''}) {
    final DateTime? parsed = parseFlexibleDate(raw);
    if (parsed == null) {
      return fallback;
    }
    return formatServerDate(parsed, fallback: fallback);
  }

  static String _normalizeFrappeFormat(String? rawFormat) {
    final String normalized = (rawFormat ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return _defaultFrappeDateFormat;
    }
    return normalized;
  }

  static String _toIntlDatePattern(String frappePattern) {
    final List<_DateToken> tokens = <_DateToken>[
      const _DateToken('mmmm', 'MMMM'),
      const _DateToken('mmm', 'MMM'),
      const _DateToken('yyyy', 'yyyy'),
      const _DateToken('yy', 'yy'),
      const _DateToken('dd', 'dd'),
      const _DateToken('d', 'd'),
      const _DateToken('mm', 'MM'),
      const _DateToken('m', 'M'),
    ];

    final StringBuffer buffer = StringBuffer();
    final String source = frappePattern.toLowerCase();
    int index = 0;
    while (index < source.length) {
      bool matched = false;
      for (final _DateToken token in tokens) {
        if (source.startsWith(token.frappe, index)) {
          buffer.write(token.intl);
          index += token.frappe.length;
          matched = true;
          break;
        }
      }
      if (!matched) {
        buffer.write(source[index]);
        index += 1;
      }
    }
    return buffer.toString();
  }
}

class _DateToken {
  const _DateToken(this.frappe, this.intl);

  final String frappe;
  final String intl;
}
