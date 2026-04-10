import '../constants/api_constants.dart';
import '../network/frappe_api_client.dart';
import '../../features/auth/domain/entities/session_entity.dart';

class SystemSettingsRemoteDataSource {
  SystemSettingsRemoteDataSource(this._apiClient);

  final FrappeApiClient _apiClient;

  static const Duration _cacheTtl = Duration(minutes: 5);
  static _TimedCacheEntry<int>? _linkFieldResultsLimitCache;
  static _TimedCacheEntry<String>? _dateFormatCache;

  static void clearRuntimeCache() {
    _linkFieldResultsLimitCache = null;
    _dateFormatCache = null;
  }

  Future<int> fetchLinkFieldResultsLimit() async {
    final _TimedCacheEntry<int>? cached = _linkFieldResultsLimitCache;
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: <String, dynamic>{
          'doctype': 'System Settings',
          'field': 'link_field_results_limit',
        },
      );
      final int limit = _normalizeLimit(json['message']);
      _linkFieldResultsLimitCache = _TimedCacheEntry<int>(limit);
      return limit;
    } catch (_) {
      return ApiConstants.defaultPageSize;
    }
  }

  Future<String> fetchDateFormat({SessionEntity? sessionOverride}) async {
    final _TimedCacheEntry<String>? cached = _dateFormatCache;
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get_single_value',
        sessionOverride: sessionOverride,
        queryParameters: <String, dynamic>{
          'doctype': 'System Settings',
          'field': 'date_format',
        },
      );
      final String format = _normalizeDateFormat(json['message']);
      _dateFormatCache = _TimedCacheEntry<String>(format);
      return format;
    } catch (_) {
      return 'dd/mm/yyyy';
    }
  }

  int _normalizeLimit(dynamic rawValue) {
    if (rawValue is int) {
      return rawValue.clamp(1, 100);
    }
    if (rawValue is double) {
      return rawValue.round().clamp(1, 100);
    }
    final int? parsed = int.tryParse((rawValue ?? '').toString().trim());
    if (parsed == null) {
      return ApiConstants.defaultPageSize;
    }
    return parsed.clamp(1, 100);
  }

  String _normalizeDateFormat(dynamic rawValue) {
    final String normalized = (rawValue ?? '').toString().trim();
    if (normalized.isEmpty) {
      return 'dd/mm/yyyy';
    }
    return normalized;
  }
}

class _TimedCacheEntry<T> {
  _TimedCacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}
