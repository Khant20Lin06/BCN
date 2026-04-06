import 'package:talker_flutter/talker_flutter.dart';

import '../logging/app_trace.dart';
import '../network/frappe_api_client.dart';

class StockSettingsRemoteDataSource {
  StockSettingsRemoteDataSource(this._apiClient, {Talker? logger})
    : _logger = logger;

  static const String _stockSettingsDoctype = 'Stock Settings';
  static const String _defaultStockUomField = 'default_stock_uom';
  static const String _legacyStockUomField = 'stock_uom';

  final FrappeApiClient _apiClient;
  final Talker? _logger;

  static const Duration _cacheTtl = Duration(minutes: 5);
  static _TimedCacheEntry<String>? _defaultStockUomCache;

  static void clearRuntimeCache() {
    _defaultStockUomCache = null;
  }

  Future<String?> fetchDefaultStockUom() async {
    final _TimedCacheEntry<String>? cached = _defaultStockUomCache;
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      _traceInfo(
        'default_stock_uom_cache_hit',
        <String, dynamic>{'value': cached.value},
      );
      return cached.value.isEmpty ? null : cached.value;
    }

    final String normalized = await _loadDefaultStockUom();
    _defaultStockUomCache = _TimedCacheEntry<String>(normalized);
    _traceInfo(
      'default_stock_uom_resolved',
      <String, dynamic>{'value': normalized},
    );
    return normalized.isEmpty ? null : normalized;
  }

  String _normalizeUom(dynamic rawValue) {
    return (rawValue ?? '').toString().trim();
  }

  Future<String> _loadDefaultStockUom() async {
    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: <String, dynamic>{
          'doctype': _stockSettingsDoctype,
          'field': _defaultStockUomField,
        },
      );
      final String normalized = _normalizeUom(json['message']);
      _traceInfo(
        'default_stock_uom_single_value_response',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get_single_value',
          'topLevelKeys': json.keys.toList(growable: false),
          'messageType': json['message']?.runtimeType.toString(),
          'message': json['message']?.toString(),
          'normalized': normalized,
        },
      );
      if (normalized.isNotEmpty) {
        return normalized;
      }
    } catch (error) {
      _traceWarning(
        'default_stock_uom_single_value_failed',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get_single_value',
          'error': error.toString(),
        },
      );
      // Fall through to broader singleton document lookups.
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get_single_value',
        queryParameters: <String, dynamic>{
          'doctype': _stockSettingsDoctype,
          'field': _legacyStockUomField,
        },
      );
      final String normalized = _normalizeUom(json['message']);
      _traceInfo(
        'default_stock_uom_single_value_legacy_response',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get_single_value',
          'field': _legacyStockUomField,
          'topLevelKeys': json.keys.toList(growable: false),
          'messageType': json['message']?.runtimeType.toString(),
          'message': json['message']?.toString(),
          'normalized': normalized,
        },
      );
      if (normalized.isNotEmpty) {
        return normalized;
      }
    } catch (error) {
      _traceWarning(
        'default_stock_uom_single_value_legacy_failed',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get_single_value',
          'field': _legacyStockUomField,
          'error': error.toString(),
        },
      );
      // Fall through to broader singleton document lookups.
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/method/frappe.client.get',
        queryParameters: <String, dynamic>{
          'doctype': _stockSettingsDoctype,
          'name': _stockSettingsDoctype,
        },
      );
      final Map<String, dynamic> message =
          (json['message'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final String normalized = _extractStockUomFromMap(message);
      _traceInfo(
        'default_stock_uom_client_get_response',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get',
          'topLevelKeys': json.keys.toList(growable: false),
          'messageType': json['message']?.runtimeType.toString(),
          'messageKeys': message.keys.toList(growable: false),
          'defaultFieldValue': message[_defaultStockUomField]?.toString(),
          'legacyFieldValue': message[_legacyStockUomField]?.toString(),
          'normalized': normalized,
        },
      );
      if (normalized.isNotEmpty) {
        return normalized;
      }
    } catch (error) {
      _traceWarning(
        'default_stock_uom_client_get_failed',
        <String, dynamic>{
          'endpoint': '/api/method/frappe.client.get',
          'error': error.toString(),
        },
      );
      // Fall through to resource lookup.
    }

    try {
      final Map<String, dynamic> json = await _apiClient.get(
        '/api/resource/Stock Settings/Stock Settings',
        queryParameters: <String, dynamic>{
          'fields': '["default_stock_uom"]',
        },
      );
      final Map<String, dynamic> data =
          (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final String normalized = _extractStockUomFromMap(data);
      _traceInfo(
        'default_stock_uom_resource_response',
        <String, dynamic>{
          'endpoint': '/api/resource/Stock Settings/Stock Settings',
          'topLevelKeys': json.keys.toList(growable: false),
          'dataType': json['data']?.runtimeType.toString(),
          'dataKeys': data.keys.toList(growable: false),
          'defaultFieldValue': data[_defaultStockUomField]?.toString(),
          'legacyFieldValue': data[_legacyStockUomField]?.toString(),
          'normalized': normalized,
        },
      );
      return normalized;
    } catch (error) {
      _traceWarning(
        'default_stock_uom_resource_failed',
        <String, dynamic>{
          'endpoint': '/api/resource/Stock Settings/Stock Settings',
          'error': error.toString(),
        },
      );
      return '';
    }
  }

  void _traceInfo(String stage, Map<String, dynamic> details) {
    appTraceInfo(_logger, AppTraceDomain.item, stage: stage, details: details);
  }

  void _traceWarning(String stage, Map<String, dynamic> details) {
    appTraceWarning(
      _logger,
      AppTraceDomain.item,
      stage: stage,
      details: details,
    );
  }

  String _extractStockUomFromMap(Map<String, dynamic> values) {
    final String defaultField = _normalizeUom(values[_defaultStockUomField]);
    if (defaultField.isNotEmpty) {
      return defaultField;
    }
    return _normalizeUom(values[_legacyStockUomField]);
  }
}

class _TimedCacheEntry<T> {
  _TimedCacheEntry(this.value) : cachedAt = DateTime.now();

  final T value;
  final DateTime cachedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(cachedAt) > ttl;
}
