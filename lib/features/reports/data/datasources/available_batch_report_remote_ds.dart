import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/app_trace.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../domain/entities/frappe_report_filter_seed.dart';
import '../../domain/entities/frappe_report_metadata.dart';
import '../../domain/entities/frappe_report_result.dart';

final availableBatchReportRemoteDataSourceProvider =
    Provider<AvailableBatchReportRemoteDataSource>((Ref ref) {
      final FrappeApiClient apiClient = FrappeApiClient(
        storageService: ref.watch(secureStorageServiceProvider),
        dioFactory: DioFactory(ref.watch(appLoggerProvider)),
      );
      return AvailableBatchReportRemoteDataSource(
        apiClient: apiClient,
        storageService: ref.watch(secureStorageServiceProvider),
        logger: ref.watch(appLoggerProvider),
      );
    });

class AvailableBatchReportRemoteDataSource {
  const AvailableBatchReportRemoteDataSource({
    required FrappeApiClient apiClient,
    required SecureStorageService storageService,
    required Talker logger,
  }) : _apiClient = apiClient,
       _storageService = storageService,
       _logger = logger;

  static const String _reportName = 'Available Batch Report';
  static const Duration _metadataCacheTtl = Duration(minutes: 15);
  static const Duration _runtimeDefaultsTtl = Duration(minutes: 10);
  static const Duration _companyOptionsTtl = Duration(minutes: 10);
  static const Duration _reportCacheTtl = Duration(minutes: 10);

  static _CachedAvailableBatchMetadataValue? _metadataCache;
  static _CachedAvailableBatchRuntimeDefaultsValue? _runtimeDefaultsCache;
  static _CachedAvailableBatchCompanyOptionsValue? _companyOptionsCache;
  static final Map<String, _CachedAvailableBatchReportValue> _reportCache =
      <String, _CachedAvailableBatchReportValue>{};

  final FrappeApiClient _apiClient;
  final SecureStorageService _storageService;
  final Talker _logger;

  Future<FrappeReportFilterSeed> fetchFilterSeed() async {
    final List<dynamic> values = await Future.wait<dynamic>(<Future<dynamic>>[
      _fetchRuntimeDefaults(),
      _fetchCompanyOptions(),
      _fetchReportMetadata(),
      _fetchItemOptions(),
      _fetchWarehouseOptions(),
      _fetchWarehouseTypeOptions(),
      _fetchBatchNoOptions(),
    ]);
    final _AvailableBatchRuntimeDefaults defaults =
        values[0] as _AvailableBatchRuntimeDefaults;
    final List<String> companyOptions = values[1] as List<String>;
    final FrappeReportMetadata metadata = values[2] as FrappeReportMetadata;
    final List<String> itemOptions = values[3] as List<String>;
    final List<String> warehouseOptions = values[4] as List<String>;
    final List<String> warehouseTypeOptions = values[5] as List<String>;
    final List<String> batchNoOptions = values[6] as List<String>;
    final FrappeReportFilterMetadata? dateFilter = _resolveDateFilter(metadata);
    final Map<String, dynamic> rememberedFilters =
        await _getRememberedFilters();
    final String? rememberedCompany = _asTrimmedString(
      rememberedFilters['company'],
    ).isNotEmpty
        ? _asTrimmedString(rememberedFilters['company'])
        : null;
    final DateTime preferredDate = _resolveSeedDateFromFilters(
      rememberedFilters,
      metadata,
    );
    final Set<String> mergedCompanies = <String>{
      ...companyOptions.where((String value) => value.trim().isNotEmpty),
      if ((defaults.company ?? '').trim().isNotEmpty) defaults.company!.trim(),
      if ((rememberedCompany ?? '').trim().isNotEmpty) rememberedCompany!.trim(),
    };

    return FrappeReportFilterSeed(
      companyOptions: mergedCompanies.toList(growable: false),
      itemOptions: itemOptions,
      warehouseOptions: warehouseOptions,
      warehouseTypeOptions: warehouseTypeOptions,
      batchNoOptions: batchNoOptions,
      defaultCompany: _firstNonEmpty(<String?>[
        rememberedCompany,
        _resolveMetadataDefaultCompany(metadata),
        (defaults.company ?? '').trim().isNotEmpty ? defaults.company!.trim() : null,
      ]),
      defaultItem: _asTrimmedString(
        rememberedFilters['item_code'] ?? rememberedFilters['item'],
      ).isNotEmpty
          ? _asTrimmedString(
              rememberedFilters['item_code'] ?? rememberedFilters['item'],
            )
          : null,
      defaultWarehouse: _asTrimmedString(
        rememberedFilters['warehouse'],
      ).isNotEmpty
          ? _asTrimmedString(rememberedFilters['warehouse'])
          : null,
      defaultWarehouseType: _asTrimmedString(
        rememberedFilters['warehouse_type'],
      ).isNotEmpty
          ? _asTrimmedString(rememberedFilters['warehouse_type'])
          : null,
      defaultBatchNo: _asTrimmedString(
        rememberedFilters['batch_no'],
      ).isNotEmpty
          ? _asTrimmedString(rememberedFilters['batch_no'])
          : null,
      defaultIncludeExpiredBatches: _asBool(
        rememberedFilters['include_expired_batches'],
      ),
      defaultShowItemName: _asBool(rememberedFilters['show_item_name']),
      defaultDate: preferredDate,
      showCompany: true,
      showDate: dateFilter != null,
      showItem: true,
      showWarehouse: true,
      showWarehouseType: true,
      showBatchNo: true,
      showIncludeExpiredBatches: true,
      showShowItemName: true,
    );
  }

  Future<FrappeReportResult> fetchReport({
    bool forceRefresh = false,
    Map<String, dynamic>? overrideFilters,
  }) async {
    final FrappeReportMetadata metadata = await _fetchReportMetadata();
    final Map<String, dynamic> rememberedFilters =
        await _getRememberedFilters();
    final String? overrideCompany = _asTrimmedString(
      overrideFilters?['company'],
    ).isNotEmpty
        ? _asTrimmedString(overrideFilters?['company'])
        : null;
    String? company = overrideCompany;
    if (company == null) {
      final List<dynamic> values = await Future.wait<dynamic>(<Future<dynamic>>[
        _fetchRuntimeDefaults(),
        _fetchCompanyOptions(),
      ]);
      final _AvailableBatchRuntimeDefaults defaults =
          values[0] as _AvailableBatchRuntimeDefaults;
      final List<String> companyOptions = values[1] as List<String>;
      company = _firstNonEmpty(<String?>[
        _asTrimmedString(rememberedFilters['company']).isNotEmpty
            ? _asTrimmedString(rememberedFilters['company'])
            : null,
        defaults.company,
        companyOptions.isNotEmpty ? companyOptions.first : null,
      ]);
    }
    if (company == null) {
      throw AppException(
        message: 'Missing required report filter: Company.',
      );
    }

    final String rawDate = _firstNonEmpty(<String?>[
          overrideFilters?['date']?.toString(),
          _extractRememberedDateText(rememberedFilters, metadata),
          AppDateFormat.formatDisplayDate(DateTime.now()),
        ]) ??
        AppDateFormat.formatDisplayDate(DateTime.now());
    final DateTime parsedDate =
        AppDateFormat.parseFlexibleDate(rawDate) ?? DateTime.now();
    final Map<String, dynamic> filters = _compactWebsiteFilters(
      _buildWebsiteLikeFilters(
      metadata: metadata,
      company: company,
      overrideFilters: overrideFilters,
      rememberedFilters: rememberedFilters,
      parsedDate: parsedDate,
      ),
    );
    await _traceEvent(
      stage: 'website_like_filters',
      extra: <String, dynamic>{'filters': filters},
    );

    final String cacheKey = jsonEncode(filters);
    final _CachedAvailableBatchReportValue? cached = _reportCache[cacheKey];
    if (!forceRefresh &&
        cached != null &&
        !cached.isExpired(_reportCacheTtl)) {
      return cached.result;
    }

    try {
      await _storageService.savePreferredAvailableBatchFilters(filters);
      final FrappeReportResult result = await _runReport(
        filters,
        metadata: metadata,
      );
      _reportCache[cacheKey] = _CachedAvailableBatchReportValue(result);
      if (filters.containsKey('date') ||
          filters.containsKey('on_this_date') ||
          filters.containsKey('posting_date') ||
          filters.containsKey('as_on_date')) {
        await _storageService.savePreferredAvailableBatchDate(
          AppDateFormat.formatServerDate(parsedDate),
        );
      }
      return result;
    } catch (error) {
      await _traceEvent(
        stage: 'single_run_failed',
        extra: <String, dynamic>{
          'filters': filters,
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      throw _toReportException(error);
    }
  }

  Map<String, dynamic> _buildWebsiteLikeFilters({
    required FrappeReportMetadata metadata,
    required String company,
    required Map<String, dynamic>? overrideFilters,
    required Map<String, dynamic> rememberedFilters,
    required DateTime parsedDate,
  }) {
    final Map<String, FrappeReportFilterMetadata> filterMap =
        <String, FrappeReportFilterMetadata>{
          for (final FrappeReportFilterMetadata filter in metadata.filters)
            filter.fieldname: filter,
        };
    final Map<String, dynamic> filters = <String, dynamic>{};
    final String serverDate = AppDateFormat.formatServerDate(parsedDate);

    filters['company'] = company;

    final FrappeReportFilterMetadata? dateFilter = _resolveDateFilter(metadata);
    if (dateFilter != null) {
      final String resolvedDate = _firstNonEmpty(<String?>[
            overrideFilters?['date']?.toString(),
            overrideFilters?[dateFilter.fieldname]?.toString(),
            _extractRememberedDateText(rememberedFilters, metadata),
          ]) ??
          serverDate;
      final DateTime? preferredDate = AppDateFormat.parseFlexibleDate(
        resolvedDate,
      );
      filters[dateFilter.fieldname] = AppDateFormat.formatServerDate(
        preferredDate ?? parsedDate,
      );
    }

    final String? itemValue = _firstNonEmpty(<String?>[
      overrideFilters?['item_code']?.toString(),
      overrideFilters?['item']?.toString(),
      rememberedFilters['item_code']?.toString(),
      rememberedFilters['item']?.toString(),
    ]);
    if (filterMap.containsKey('item_code')) {
      filters['item_code'] = itemValue ?? '';
    } else if (filterMap.containsKey('item')) {
      filters['item'] = itemValue ?? '';
    }

    if (filterMap.containsKey('warehouse')) {
      filters['warehouse'] = _firstNonEmpty(<String?>[
            _asTrimmedString(overrideFilters?['warehouse']).isNotEmpty
                ? _asTrimmedString(overrideFilters?['warehouse'])
                : null,
            _asTrimmedString(rememberedFilters['warehouse']).isNotEmpty
                ? _asTrimmedString(rememberedFilters['warehouse'])
                : null,
          ]) ??
          '';
    }
    if (filterMap.containsKey('warehouse_type')) {
      filters['warehouse_type'] = _firstNonEmpty(<String?>[
            _asTrimmedString(overrideFilters?['warehouse_type']).isNotEmpty
                ? _asTrimmedString(overrideFilters?['warehouse_type'])
                : null,
            _asTrimmedString(rememberedFilters['warehouse_type']).isNotEmpty
                ? _asTrimmedString(rememberedFilters['warehouse_type'])
                : null,
          ]) ??
          '';
    }
    if (filterMap.containsKey('batch_no')) {
      filters['batch_no'] = _firstNonEmpty(<String?>[
            _asTrimmedString(overrideFilters?['batch_no']).isNotEmpty
                ? _asTrimmedString(overrideFilters?['batch_no'])
                : null,
            _asTrimmedString(rememberedFilters['batch_no']).isNotEmpty
                ? _asTrimmedString(rememberedFilters['batch_no'])
                : null,
          ]) ??
          '';
    }

    for (final String fieldName in <String>[
      'include_expired_batches',
      'show_item_name',
    ]) {
      final FrappeReportFilterMetadata? filter = filterMap[fieldName];
      if (filter == null) {
        continue;
      }
      filters[fieldName] = _normalizeCheckboxValue(
        overrideFilters?[fieldName] ??
            rememberedFilters[fieldName] ??
            filter.defaultValue,
      );
    }

    for (final FrappeReportFilterMetadata filter in metadata.filters) {
      if (filters.containsKey(filter.fieldname)) {
        continue;
      }
      if (rememberedFilters.containsKey(filter.fieldname)) {
        final dynamic remembered = rememberedFilters[filter.fieldname];
        if (remembered != null) {
          filters[filter.fieldname] = (filter.fieldtype ?? '').trim().toLowerCase() ==
                  'check'
              ? _normalizeCheckboxValue(remembered)
              : remembered;
          continue;
        }
      }
      if (!filter.hidden && !filter.required && !filter.hasDefaultValue) {
        continue;
      }
      final dynamic defaultValue = _normalizeFilterDefault(filter);
      if (defaultValue == null) {
        continue;
      }
      filters[filter.fieldname] = defaultValue;
    }

    return filters;
  }

  Future<FrappeReportResult> _runReport(
    Map<String, dynamic> filters, {
    required FrappeReportMetadata metadata,
  }) async {
    final Map<String, dynamic> args = <String, dynamic>{
      'report_name': _reportName,
      'filters': jsonEncode(filters),
      'ignore_prepared_report': 1,
      if (metadata.areDefaultFilters != null)
        'are_default_filters': metadata.areDefaultFilters! ? 1 : 0,
      if (metadata.isTree) 'is_tree': 1,
      if ((metadata.parentField ?? '').trim().isNotEmpty)
        'parent_field': metadata.parentField!.trim(),
    };

    await _traceRequest(
      stage: 'run_get',
      method: 'GET',
      path: ApiConstants.queryReportRunPath,
      queryParameters: args,
    );

    try {
      final Response<dynamic> response = await _apiClient.getRaw(
        ApiConstants.queryReportRunPath,
        queryParameters: args,
        receiveTimeout: const Duration(seconds: 90),
      );
      await _traceEvent(
        stage: 'run_get_success',
        extra: <String, dynamic>{
          'status': response.statusCode,
          'snippet': _payloadSnippet(response.data),
        },
      );
      final Map<String, dynamic> json =
          _asStringDynamicMap(response.data) ?? <String, dynamic>{};
      return _parseReportResult(json['message'] ?? json['data'] ?? json);
    } on DioException catch (getError) {
      await _traceEvent(
        stage: 'run_get_failed',
        extra: <String, dynamic>{
          'status': getError.response?.statusCode,
          'message': extractUsefulServerMessage(getError) ?? getError.toString(),
          'snippet': _payloadSnippet(getError.response?.data),
        },
      );

      await _traceRequest(
        stage: 'run_post_fallback',
        method: 'POST',
        path: ApiConstants.queryReportRunPath,
        data: args,
      );
      try {
        final Response<dynamic> response = await _apiClient.postRaw(
          ApiConstants.queryReportRunPath,
          data: args,
          receiveTimeout: const Duration(seconds: 90),
        );
        await _traceEvent(
          stage: 'run_post_success',
          extra: <String, dynamic>{
            'status': response.statusCode,
            'snippet': _payloadSnippet(response.data),
          },
        );
        final Map<String, dynamic> json =
            _asStringDynamicMap(response.data) ?? <String, dynamic>{};
        return _parseReportResult(json['message'] ?? json['data'] ?? json);
      } on DioException catch (postError) {
        final String message =
            extractUsefulServerMessage(postError) ??
            extractUsefulServerMessage(getError) ??
            'Unable to load the report from the server.';
        await _traceEvent(
          stage: 'run_post_failed',
          extra: <String, dynamic>{
            'status': postError.response?.statusCode,
            'message': message,
            'snippet': _payloadSnippet(postError.response?.data),
          },
        );
        throw AppException(
          message: message,
          statusCode: postError.response?.statusCode ?? getError.response?.statusCode,
        );
      }
    }
  }

  Future<FrappeReportMetadata> _fetchReportMetadata() async {
    final _CachedAvailableBatchMetadataValue? cached = _metadataCache;
    if (cached != null && !cached.isExpired(_metadataCacheTtl)) {
      return cached.value;
    }

    await _traceRequest(
      stage: 'metadata_get_script',
      method: 'GET',
      path: ApiConstants.queryReportGetScriptPath,
      queryParameters: const <String, dynamic>{'report_name': _reportName},
    );

    try {
      final Response<dynamic> response = await _apiClient.getRaw(
        ApiConstants.queryReportGetScriptPath,
        queryParameters: const <String, dynamic>{'report_name': _reportName},
      );
      await _traceEvent(
        stage: 'metadata_get_script_success',
        extra: <String, dynamic>{
          'status': response.statusCode,
          'snippet': _payloadSnippet(response.data),
        },
      );
      final Map<String, dynamic> json =
          _asStringDynamicMap(response.data) ?? <String, dynamic>{};
      final dynamic payload = json['message'] ?? json['data'] ?? json;
      FrappeReportMetadata metadata = _parseReportMetadata(
        payload,
      ).merge(_buildCompatibilityMetadata());
      if (metadata.filters.isEmpty ||
          metadata.filters.every(
            (FrappeReportFilterMetadata filter) =>
                _buildCompatibilityMetadata().filters.any(
                  (FrappeReportFilterMetadata compatibility) =>
                      compatibility.fieldname == filter.fieldname,
                ),
          )) {
        final FrappeReportMetadata? reportDocMetadata =
            await _fetchReportDocMetadata();
        if (reportDocMetadata != null) {
          metadata = metadata.merge(reportDocMetadata);
        }
      }
      await _traceEvent(
        stage: 'metadata_resolved',
        extra: <String, dynamic>{
          'filters': metadata.filters
              .map(
                (FrappeReportFilterMetadata filter) => <String, dynamic>{
                  'fieldname': filter.fieldname,
                  'fieldtype': filter.fieldtype,
                  'required': filter.required,
                  'hidden': filter.hidden,
                  'default': filter.defaultValue,
                },
              )
              .toList(growable: false),
        },
      );
      _metadataCache = _CachedAvailableBatchMetadataValue(metadata);
      return metadata;
    } catch (error) {
      await _traceEvent(
        stage: 'metadata_get_script_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
          'snippet': error is DioException
              ? _payloadSnippet(error.response?.data)
              : error.toString(),
        },
      );
      final FrappeReportMetadata metadata = _buildCompatibilityMetadata();
      _metadataCache = _CachedAvailableBatchMetadataValue(metadata);
      return metadata;
    }
  }

  FrappeReportMetadata _parseReportMetadata(dynamic payload) {
    if (payload is! Map) {
      return FrappeReportMetadata(
        reportName: _reportName,
        filters: const <FrappeReportFilterMetadata>[],
      );
    }

    List<FrappeReportFilterMetadata> filters = _parseFilterMetadata(
      payload['filters'] ?? payload['report_filters'],
    );
    if (filters.isEmpty) {
      filters = _parseFilterMetadataFromScript(_asTrimmedString(payload['script']));
    }

    return FrappeReportMetadata(
      reportName: _reportName,
      filters: filters,
      isTree: _asBool(payload['is_tree']) || _asBool(payload['tree']),
      parentField: _asTrimmedString(payload['parent_field']),
      areDefaultFilters: _asNullableBool(payload['are_default_filters']),
    );
  }

  List<FrappeReportFilterMetadata> _parseFilterMetadata(dynamic raw) {
    dynamic payload = raw;
    if (payload is String) {
      final String trimmed = payload.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        try {
          payload = jsonDecode(trimmed);
        } catch (_) {
          return const <FrappeReportFilterMetadata>[];
        }
      } else {
        return const <FrappeReportFilterMetadata>[];
      }
    }

    if (payload is! List) {
      return const <FrappeReportFilterMetadata>[];
    }

    final List<FrappeReportFilterMetadata> filters =
        <FrappeReportFilterMetadata>[];
    for (final dynamic entry in payload) {
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String fieldname = _asTrimmedString(row['fieldname']);
      if (fieldname.isEmpty) {
        continue;
      }
      filters.add(
        FrappeReportFilterMetadata(
          fieldname: fieldname,
          label: _asTrimmedString(row['label']).isNotEmpty
              ? _asTrimmedString(row['label'])
              : fieldname,
          fieldtype: _asTrimmedString(row['fieldtype']),
          options: _asTrimmedString(row['options']),
          required: _asBool(row['reqd']) || _asBool(row['required']),
          hidden: _asBool(row['hidden']),
          defaultValue: row.containsKey('default') ? row['default'] : null,
        ),
      );
    }
    return filters;
  }

  List<FrappeReportFilterMetadata> _parseFilterMetadataFromScript(
    String script,
  ) {
    if (script.trim().isEmpty) {
      return const <FrappeReportFilterMetadata>[];
    }
    final String? filtersArray = _extractNamedArray(script, 'filters');
    if (filtersArray == null || filtersArray.trim().isEmpty) {
      return const <FrappeReportFilterMetadata>[];
    }

    final List<String> objects = _extractTopLevelObjects(filtersArray);
    final List<FrappeReportFilterMetadata> filters =
        <FrappeReportFilterMetadata>[];
    for (final String objectText in objects) {
      final String fieldname = _extractJsStringProperty(
        objectText,
        'fieldname',
      );
      if (fieldname.isEmpty) {
        continue;
      }
      final String label = _extractJsLabelProperty(objectText, 'label');
      final String fieldtype = _extractJsStringProperty(
        objectText,
        'fieldtype',
      );
      final String options = _extractJsStringProperty(objectText, 'options');
      final dynamic defaultValue = _extractJsPropertyValue(
        objectText,
        'default',
      );
      filters.add(
        FrappeReportFilterMetadata(
          fieldname: fieldname,
          label: label.isNotEmpty ? label : fieldname,
          fieldtype: fieldtype,
          options: options,
          required: _extractJsBoolProperty(objectText, 'reqd') ||
              _extractJsBoolProperty(objectText, 'required'),
          hidden: _extractJsBoolProperty(objectText, 'hidden'),
          defaultValue: defaultValue,
        ),
      );
    }

    return filters;
  }

  Future<FrappeReportMetadata?> _fetchReportDocMetadata() async {
    final String encodedReportName = Uri.encodeComponent(_reportName);
    final String path = '${ApiConstants.reportPath}/$encodedReportName';

    await _traceRequest(
      stage: 'metadata_report_doc',
      method: 'GET',
      path: path,
    );

    try {
      final Response<dynamic> response = await _apiClient.getRaw(path);
      final Map<String, dynamic> json =
          _asStringDynamicMap(response.data) ?? <String, dynamic>{};
      final Map<String, dynamic>? doc = _asStringDynamicMap(json['data']);
      if (doc == null) {
        return null;
      }

      List<FrappeReportFilterMetadata> filters = _parseFilterMetadata(
        doc['filters'],
      );
      if (filters.isEmpty) {
        final Map<String, dynamic>? reportJson = _asStringDynamicMap(
          doc['json'],
        );
        if (reportJson != null) {
          filters = _parseFilterMetadata(
            reportJson['filters'] ?? reportJson['report_filters'],
          );
        }
      }
      if (filters.isEmpty) {
        return null;
      }

      await _traceEvent(
        stage: 'metadata_report_doc_success',
        extra: <String, dynamic>{'status': response.statusCode},
      );
      return FrappeReportMetadata(
        reportName: _reportName,
        filters: filters,
      );
    } catch (error) {
      await _traceEvent(
        stage: 'metadata_report_doc_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return null;
    }
  }

  String? _extractNamedArray(String source, String propertyName) {
    final RegExp propertyPattern = RegExp('$propertyName\\s*:\\s*\\[');
    final RegExpMatch? match = propertyPattern.firstMatch(source);
    if (match == null) {
      return null;
    }
    final int openBracketIndex = source.indexOf('[', match.start);
    if (openBracketIndex < 0) {
      return null;
    }
    final int? closeBracketIndex = _findMatchingBracket(
      source,
      openBracketIndex,
      openChar: '[',
      closeChar: ']',
    );
    if (closeBracketIndex == null) {
      return null;
    }
    return source.substring(openBracketIndex + 1, closeBracketIndex);
  }

  int? _findMatchingBracket(
    String source,
    int openIndex, {
    required String openChar,
    required String closeChar,
  }) {
    int depth = 0;
    bool inSingleQuote = false;
    bool inDoubleQuote = false;
    bool escaped = false;

    for (int index = openIndex; index < source.length; index++) {
      final String char = source[index];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (char == r'\') {
        escaped = true;
        continue;
      }
      if (!inDoubleQuote && char == "'") {
        inSingleQuote = !inSingleQuote;
        continue;
      }
      if (!inSingleQuote && char == '"') {
        inDoubleQuote = !inDoubleQuote;
        continue;
      }
      if (inSingleQuote || inDoubleQuote) {
        continue;
      }
      if (char == openChar) {
        depth++;
      } else if (char == closeChar) {
        depth--;
        if (depth == 0) {
          return index;
        }
      }
    }
    return null;
  }

  List<String> _extractTopLevelObjects(String arrayBody) {
    final List<String> objects = <String>[];
    int? objectStart;
    int depth = 0;
    bool inSingleQuote = false;
    bool inDoubleQuote = false;
    bool escaped = false;

    for (int index = 0; index < arrayBody.length; index++) {
      final String char = arrayBody[index];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (char == r'\') {
        escaped = true;
        continue;
      }
      if (!inDoubleQuote && char == "'") {
        inSingleQuote = !inSingleQuote;
        continue;
      }
      if (!inSingleQuote && char == '"') {
        inDoubleQuote = !inDoubleQuote;
        continue;
      }
      if (inSingleQuote || inDoubleQuote) {
        continue;
      }

      if (char == '{') {
        depth++;
        objectStart ??= index;
      } else if (char == '}') {
        depth--;
        if (depth == 0 && objectStart != null) {
          objects.add(arrayBody.substring(objectStart, index + 1));
          objectStart = null;
        }
      }
    }

    return objects;
  }

  String _extractJsStringProperty(String objectText, String propertyName) {
    final RegExp pattern = RegExp(
      '$propertyName\\s*:\\s*[\'"]([^\'"]+)[\'"]',
      caseSensitive: false,
    );
    final RegExpMatch? match = pattern.firstMatch(objectText);
    return match?.group(1)?.trim() ?? '';
  }

  String _extractJsLabelProperty(String objectText, String propertyName) {
    final RegExp directPattern = RegExp(
      '$propertyName\\s*:\\s*(?:__\\(\\s*)?[\'"]([^\'"]+)[\'"]',
      caseSensitive: false,
    );
    final RegExpMatch? directMatch = directPattern.firstMatch(objectText);
    return directMatch?.group(1)?.trim() ?? '';
  }

  bool _extractJsBoolProperty(String objectText, String propertyName) {
    final dynamic value = _extractJsPropertyValue(objectText, propertyName);
    return _asBool(value);
  }

  dynamic _extractJsPropertyValue(String objectText, String propertyName) {
    final RegExp propertyPattern = RegExp(
      '$propertyName\\s*:',
      caseSensitive: false,
    );
    final RegExpMatch? match = propertyPattern.firstMatch(objectText);
    if (match == null) {
      return null;
    }
    int index = match.end;
    while (index < objectText.length && objectText[index].trim().isEmpty) {
      index++;
    }

    final StringBuffer buffer = StringBuffer();
    int braceDepth = 0;
    int bracketDepth = 0;
    int parenDepth = 0;
    bool inSingleQuote = false;
    bool inDoubleQuote = false;
    bool escaped = false;

    for (; index < objectText.length; index++) {
      final String char = objectText[index];
      if (escaped) {
        buffer.write(char);
        escaped = false;
        continue;
      }
      if (char == r'\') {
        buffer.write(char);
        escaped = true;
        continue;
      }
      if (!inDoubleQuote && char == "'") {
        inSingleQuote = !inSingleQuote;
        buffer.write(char);
        continue;
      }
      if (!inSingleQuote && char == '"') {
        inDoubleQuote = !inDoubleQuote;
        buffer.write(char);
        continue;
      }
      if (!inSingleQuote && !inDoubleQuote) {
        if (char == '{') {
          braceDepth++;
        } else if (char == '}') {
          if (braceDepth == 0 && bracketDepth == 0 && parenDepth == 0) {
            break;
          }
          braceDepth--;
        } else if (char == '[') {
          bracketDepth++;
        } else if (char == ']') {
          bracketDepth--;
        } else if (char == '(') {
          parenDepth++;
        } else if (char == ')') {
          parenDepth--;
        } else if (char == ',' &&
            braceDepth == 0 &&
            bracketDepth == 0 &&
            parenDepth == 0) {
          break;
        }
      }
      buffer.write(char);
    }

    return _decodeJsLiteral(buffer.toString().trim());
  }

  dynamic _decodeJsLiteral(String raw) {
    final String text = raw.trim();
    if (text.isEmpty) {
      return null;
    }
    if ((text.startsWith('"') && text.endsWith('"')) ||
        (text.startsWith("'") && text.endsWith("'"))) {
      return text.substring(1, text.length - 1);
    }
    if (text == 'true') {
      return true;
    }
    if (text == 'false') {
      return false;
    }
    final num? numeric = num.tryParse(text);
    if (numeric != null) {
      return numeric;
    }
    return text;
  }

  @visibleForTesting
  static int normalizeCheckboxValueForTesting(dynamic value) {
    if (value is bool) return value ? 1 : 0;
    if (value is num) return value != 0 ? 1 : 0;
    final String text = value?.toString().trim().toLowerCase() ?? '';
    if (text == '1' || text == 'true' || text == 'yes') return 1;
    return 0;
  }

  @visibleForTesting
  static bool shouldSendFilterValueForTesting(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is bool) return value;
    if (value is num) return value != 0;
    return true;
  }

  FrappeReportMetadata _buildCompatibilityMetadata() {
    return const FrappeReportMetadata(
      reportName: _reportName,
      filters: <FrappeReportFilterMetadata>[
        FrappeReportFilterMetadata(
          fieldname: 'company',
          label: 'Company',
          fieldtype: 'Link',
          options: 'Company',
          required: true,
        ),
        FrappeReportFilterMetadata(
          fieldname: 'date',
          label: 'Date',
          fieldtype: 'Date',
          required: true,
        ),
        FrappeReportFilterMetadata(
          fieldname: 'item_code',
          label: 'Item',
          fieldtype: 'Link',
          options: 'Item',
        ),
        FrappeReportFilterMetadata(
          fieldname: 'warehouse',
          label: 'Warehouse',
          fieldtype: 'Link',
          options: 'Warehouse',
        ),
        FrappeReportFilterMetadata(
          fieldname: 'warehouse_type',
          label: 'Warehouse Type',
          fieldtype: 'Link',
          options: 'Warehouse Type',
        ),
        FrappeReportFilterMetadata(
          fieldname: 'batch_no',
          label: 'Batch No',
          fieldtype: 'Link',
          options: 'Batch',
        ),
        FrappeReportFilterMetadata(
          fieldname: 'include_expired_batches',
          label: 'Include Expired Batches',
          fieldtype: 'Check',
          defaultValue: 0,
        ),
        FrappeReportFilterMetadata(
          fieldname: 'show_item_name',
          label: 'Show Item Name',
          fieldtype: 'Check',
          defaultValue: 0,
        ),
      ],
    );
  }

  FrappeReportFilterMetadata? _resolveDateFilter(FrappeReportMetadata metadata) {
    for (final String field in <String>[
      'date',
      'on_this_date',
      'posting_date',
      'as_on_date',
    ]) {
      for (final FrappeReportFilterMetadata filter in metadata.filters) {
        if (filter.fieldname.trim().toLowerCase() == field) {
          return filter;
        }
      }
    }
    return null;
  }

  dynamic _normalizeFilterDefault(FrappeReportFilterMetadata filter) {
    final dynamic resolved = _resolveServerDefault(filter);
    if (resolved == null) {
      return null;
    }
    if ((filter.fieldtype ?? '').trim().toLowerCase() == 'check') {
      return _normalizeCheckboxValue(resolved);
    }
    final String textValue = _asTrimmedString(resolved);
    return textValue.isEmpty ? resolved : textValue;
  }

  dynamic _resolveServerDefault(FrappeReportFilterMetadata filter) {
    if (!filter.hasDefaultValue) {
      return null;
    }

    final dynamic raw = filter.defaultValue;
    if (raw is bool) {
      return raw ? 1 : 0;
    }
    if (raw is num) {
      return raw;
    }
    if (raw is! String) {
      return raw;
    }

    final String text = raw.trim();
    if (text.isEmpty) {
      return null;
    }

    final String lower = text.toLowerCase();
    if (lower == 'today' ||
        lower.contains('get_today') ||
        lower.contains('today()')) {
      return AppDateFormat.formatServerDate(DateTime.now());
    }
    if (lower.contains('month_start')) {
      final DateTime now = DateTime.now();
      return AppDateFormat.formatServerDate(DateTime(now.year, now.month, 1));
    }
    if (lower.contains('month_end')) {
      final DateTime now = DateTime.now();
      return AppDateFormat.formatServerDate(DateTime(now.year, now.month + 1, 0));
    }
    return text;
  }

  int _normalizeCheckboxValue(dynamic value) {
    if (value is bool) {
      return value ? 1 : 0;
    }
    if (value is num) {
      return value != 0 ? 1 : 0;
    }
    final String text = _asTrimmedString(value).toLowerCase();
    if (text == '1' || text == 'true' || text == 'yes') {
      return 1;
    }
    return 0;
  }

  Map<String, dynamic> _compactWebsiteFilters(Map<String, dynamic> filters) {
    final Map<String, dynamic> compacted = <String, dynamic>{};
    filters.forEach((String key, dynamic value) {
      if (_shouldSendFilterValue(value)) {
        compacted[key] = value;
      }
    });
    return compacted;
  }

  bool _shouldSendFilterValue(dynamic value) {
    if (value == null) {
      return false;
    }
    if (value is String) {
      return value.trim().isNotEmpty;
    }
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    return true;
  }

  Future<Map<String, dynamic>> _getRememberedFilters() async {
    final Map<String, dynamic>? stored =
        await _storageService.getPreferredAvailableBatchFilters();
    if (stored == null) {
      return <String, dynamic>{};
    }
    return Map<String, dynamic>.from(stored);
  }

  DateTime _resolveSeedDateFromFilters(
    Map<String, dynamic> filters,
    FrappeReportMetadata metadata,
  ) {
    final String? rememberedDate = _extractRememberedDateText(filters, metadata);
    final DateTime? parsed = rememberedDate == null
        ? null
        : AppDateFormat.parseFlexibleDate(rememberedDate);
    if (parsed != null) {
      return parsed;
    }
    final FrappeReportFilterMetadata? dateFilter = _resolveDateFilter(metadata);
    if (dateFilter != null) {
      final dynamic defaultValue = _normalizeFilterDefault(dateFilter);
      final DateTime? defaultDate = AppDateFormat.parseFlexibleDate(
        defaultValue?.toString(),
      );
      if (defaultDate != null) {
        return defaultDate;
      }
    }
    return parsed ?? DateTime.now();
  }

  String? _resolveMetadataDefaultCompany(FrappeReportMetadata metadata) {
    for (final FrappeReportFilterMetadata filter in metadata.filters) {
      if (filter.fieldname.trim().toLowerCase() != 'company') {
        continue;
      }
      final String value = _asTrimmedString(_normalizeFilterDefault(filter));
      if (value.isNotEmpty && !value.toLowerCase().contains('company')) {
        return value;
      }
    }
    return null;
  }

  String? _extractRememberedDateText(
    Map<String, dynamic> filters,
    FrappeReportMetadata metadata,
  ) {
    final FrappeReportFilterMetadata? dateFilter = _resolveDateFilter(metadata);
    if (dateFilter != null) {
      final String direct = _asTrimmedString(filters[dateFilter.fieldname]);
      if (direct.isNotEmpty) {
        return direct;
      }
    }
    for (final String key in <String>[
      'date',
      'on_this_date',
      'posting_date',
      'as_on_date',
    ]) {
      final String value = _asTrimmedString(filters[key]);
      if (value.isNotEmpty) {
        return value;
      }
    }
    return null;
  }

  Future<_AvailableBatchRuntimeDefaults> _fetchRuntimeDefaults() async {
    final _CachedAvailableBatchRuntimeDefaultsValue? cached =
        _runtimeDefaultsCache;
    if (cached != null && !cached.isExpired(_runtimeDefaultsTtl)) {
      return cached.value;
    }

    try {
      final _AvailableBatchRuntimeDefaults defaults =
          await _loadRuntimeDefaults();
      await _traceEvent(
        stage: 'runtime_defaults_loaded',
        extra: <String, dynamic>{'company': defaults.company},
      );
      _runtimeDefaultsCache =
          _CachedAvailableBatchRuntimeDefaultsValue(defaults);
      return defaults;
    } catch (error) {
      await _traceEvent(
        stage: 'runtime_defaults_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const _AvailableBatchRuntimeDefaults();
    }
  }

  Future<_AvailableBatchRuntimeDefaults> _loadRuntimeDefaults() async {
    final session = await _storageService.getSession();
    final String username = session?.username.trim() ?? '';
    if (username.isEmpty) {
      return const _AvailableBatchRuntimeDefaults();
    }

    const int pageSize = 200;
    int offset = 0;
    final List<Map<String, dynamic>> profiles = <Map<String, dynamic>>[];

    while (true) {
      final Map<String, dynamic> queryParameters = <String, dynamic>{
        'fields': jsonEncode(<String>[
          'name',
          'company',
          'warehouse',
          'applicable_for_users',
        ]),
        'order_by': 'modified desc',
        'limit_start': offset,
        'limit_page_length': pageSize,
      };
      await _traceRequest(
        stage: 'pos_profile_lookup',
        method: 'GET',
        path: ApiConstants.posProfilePath,
        queryParameters: queryParameters,
      );
      final Map<String, dynamic> json = await _apiClient.get(
        ApiConstants.posProfilePath,
        queryParameters: queryParameters,
      );
      final List<Map<String, dynamic>> rows = _extractMapRows(json['data']);
      profiles.addAll(rows);
      if (rows.length < pageSize) {
        break;
      }
      offset += pageSize;
    }

    for (final Map<String, dynamic> row in profiles) {
      final List<String> users = _extractApplicableUsers(
        row['applicable_for_users'],
      );
      if (users.isNotEmpty && !users.contains(username)) {
        continue;
      }
      return _AvailableBatchRuntimeDefaults(
        company: _asTrimmedString(row['company']),
      );
    }

    if (profiles.isNotEmpty) {
      return _AvailableBatchRuntimeDefaults(
        company: _asTrimmedString(profiles.first['company']),
      );
    }

    return const _AvailableBatchRuntimeDefaults();
  }

  Future<List<String>> _fetchCompanyOptions() async {
    final _CachedAvailableBatchCompanyOptionsValue? cached =
        _companyOptionsCache;
    if (cached != null && !cached.isExpired(_companyOptionsTtl)) {
      return cached.value;
    }

    try {
      await _traceRequest(
        stage: 'company_lookup',
        method: 'GET',
        path: ApiConstants.companyPath,
        queryParameters: const <String, dynamic>{
          'order_by': 'name asc',
          'limit_page_length': 100,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.companyPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 100,
            },
          );
      final List<String> values = rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
      _companyOptionsCache = _CachedAvailableBatchCompanyOptionsValue(values);
      return values;
    } catch (error) {
      await _traceEvent(
        stage: 'company_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchItemOptions() async {
    try {
      await _traceRequest(
        stage: 'item_lookup',
        method: 'GET',
        path: ApiConstants.itemPath,
        queryParameters: const <String, dynamic>{
          'filters': '[["Item","disabled","=",0]]',
          'order_by': 'name asc',
          'limit_page_length': 1000,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.itemPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'filters': '[["Item","disabled","=",0]]',
              'order_by': 'name asc',
              'limit_page_length': 1000,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceEvent(
        stage: 'item_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchWarehouseOptions() async {
    try {
      await _traceRequest(
        stage: 'warehouse_lookup',
        method: 'GET',
        path: ApiConstants.warehousePath,
        queryParameters: <String, dynamic>{
          'filters': jsonEncode(<List<dynamic>>[
            <dynamic>['Warehouse', 'is_group', '=', 0],
            <dynamic>['Warehouse', 'disabled', '=', 0],
          ]),
          'order_by': 'name asc',
          'limit_page_length': 200,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.warehousePath,
            fields: const <String>['name'],
            queryParameters: <String, dynamic>{
              'filters': jsonEncode(<List<dynamic>>[
                <dynamic>['Warehouse', 'is_group', '=', 0],
                <dynamic>['Warehouse', 'disabled', '=', 0],
              ]),
              'order_by': 'name asc',
              'limit_page_length': 200,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceEvent(
        stage: 'warehouse_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchWarehouseTypeOptions() async {
    try {
      await _traceRequest(
        stage: 'warehouse_type_lookup',
        method: 'GET',
        path: '/api/resource/Warehouse Type',
        queryParameters: const <String, dynamic>{
          'order_by': 'name asc',
          'limit_page_length': 100,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: '/api/resource/Warehouse Type',
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'name asc',
              'limit_page_length': 100,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceEvent(
        stage: 'warehouse_type_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<String>> _fetchBatchNoOptions() async {
    try {
      await _traceRequest(
        stage: 'batch_no_lookup',
        method: 'GET',
        path: ApiConstants.batchPath,
        queryParameters: const <String, dynamic>{
          'order_by': 'modified desc',
          'limit_page_length': 1000,
          'fields': '["name"]',
        },
      );
      final List<Map<String, dynamic>> rows =
          await _getResourceListWithFieldFallback(
            path: ApiConstants.batchPath,
            fields: const <String>['name'],
            queryParameters: const <String, dynamic>{
              'order_by': 'modified desc',
              'limit_page_length': 1000,
            },
          );
      return rows
          .map((Map<String, dynamic> row) => _asTrimmedString(row['name']))
          .where((String value) => value.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      await _traceEvent(
        stage: 'batch_no_lookup_failed',
        extra: <String, dynamic>{
          'message': extractUsefulServerMessage(error) ?? error.toString(),
        },
      );
      return const <String>[];
    }
  }

  Future<List<Map<String, dynamic>>> _getResourceListWithFieldFallback({
    required String path,
    required List<String> fields,
    Map<String, dynamic>? queryParameters,
  }) async {
    final List<String> activeFields = List<String>.from(fields);
    String? orderBy = (queryParameters?['order_by'] as String?)?.trim();

    while (true) {
      final Map<String, dynamic> params = <String, dynamic>{
        ...?queryParameters,
        'fields': jsonEncode(activeFields),
        if (orderBy != null && orderBy.isNotEmpty) 'order_by': orderBy,
      };

      try {
        final Map<String, dynamic> json = await _apiClient.get(
          path,
          queryParameters: params,
        );
        return _extractMapRows(json['data']);
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField != null && activeFields.remove(blockedField)) {
          continue;
        }
        if (blockedField != null &&
            orderBy != null &&
            orderBy.toLowerCase().contains(blockedField.toLowerCase())) {
          orderBy = null;
          continue;
        }
        rethrow;
      }
    }
  }

  FrappeReportResult _parseReportResult(dynamic payload) {
    final Map<String, dynamic> map =
        _asStringDynamicMap(payload) ?? <String, dynamic>{};
    final List<FrappeReportColumn> columns = _parseColumns(map['columns']);
    final List<List<dynamic>> rows = _parseRows(
      map['result'] ?? map['data'] ?? map['rows'],
      columns,
    );
    final List<FrappeReportSummaryItem> summary = _parseSummary(
      map['report_summary'] ?? map['summary'],
    );
    return FrappeReportResult(
      columns: columns.isNotEmpty ? columns : _deriveColumnsFromRows(rows),
      rows: rows,
      summary: summary,
      statusMessage: _asTrimmedString(map['message']).isNotEmpty
          ? _asTrimmedString(map['message'])
          : null,
    );
  }

  List<FrappeReportColumn> _parseColumns(dynamic raw) {
    if (raw is! List) {
      return const <FrappeReportColumn>[];
    }
    final List<FrappeReportColumn> columns = <FrappeReportColumn>[];
    for (final dynamic entry in raw) {
      if (entry is String) {
        final String label = entry.trim();
        if (label.isEmpty) {
          continue;
        }
        columns.add(FrappeReportColumn(label: label, fieldname: label));
        continue;
      }
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String label = _asTrimmedString(row['label']);
      final String fieldname = _asTrimmedString(row['fieldname']).isNotEmpty
          ? _asTrimmedString(row['fieldname'])
          : label;
      if (label.isEmpty && fieldname.isEmpty) {
        continue;
      }
      columns.add(
        FrappeReportColumn(
          label: label.isNotEmpty ? label : fieldname,
          fieldname: fieldname.isNotEmpty ? fieldname : label,
          fieldtype: _asTrimmedString(row['fieldtype']),
          options: _asTrimmedString(row['options']),
        ),
      );
    }
    return columns;
  }

  List<List<dynamic>> _parseRows(
    dynamic rawRows,
    List<FrappeReportColumn> columns,
  ) {
    if (rawRows is! List) {
      return const <List<dynamic>>[];
    }

    final List<List<dynamic>> rows = <List<dynamic>>[];
    for (final dynamic entry in rawRows) {
      if (entry is List) {
        rows.add(List<dynamic>.from(entry, growable: false));
        continue;
      }
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      rows.add(
        columns
            .map(
              (FrappeReportColumn column) =>
                  row[column.fieldname] ?? row[column.label],
            )
            .toList(growable: false),
      );
    }
    return rows;
  }

  List<FrappeReportSummaryItem> _parseSummary(dynamic raw) {
    if (raw is! List) {
      return const <FrappeReportSummaryItem>[];
    }
    final List<FrappeReportSummaryItem> summary =
        <FrappeReportSummaryItem>[];
    for (final dynamic entry in raw) {
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String label = _asTrimmedString(row['label']);
      if (label.isEmpty) {
        continue;
      }
      summary.add(
        FrappeReportSummaryItem(
          label: label,
          value: row['value'],
          indicator: _asTrimmedString(row['indicator']),
        ),
      );
    }
    return summary;
  }

  List<FrappeReportColumn> _deriveColumnsFromRows(List<List<dynamic>> rows) {
    if (rows.isEmpty) {
      return const <FrappeReportColumn>[];
    }
    return List<FrappeReportColumn>.generate(
      rows.first.length,
      (int index) => FrappeReportColumn(
        label: 'Column ${index + 1}',
        fieldname: 'column_${index + 1}',
      ),
      growable: false,
    );
  }

  List<Map<String, dynamic>> _extractMapRows(dynamic payload) {
    if (payload is List<dynamic>) {
      return payload
          .map(_asStringDynamicMap)
          .whereType<Map<String, dynamic>>()
          .toList(growable: false);
    }
    if (payload is Map<String, dynamic>) {
      return _extractMapRows(payload['data'] ?? payload['message']);
    }
    return const <Map<String, dynamic>>[];
  }

  Map<String, dynamic>? _asStringDynamicMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      return raw;
    }
    if (raw is Map) {
      return raw.map(
        (dynamic key, dynamic value) =>
            MapEntry<String, dynamic>(key.toString(), value),
      );
    }
    return null;
  }

  List<String> _extractApplicableUsers(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }
    final List<String> users = <String>[];
    for (final dynamic entry in value) {
      final Map<String, dynamic>? row = _asStringDynamicMap(entry);
      if (row == null) {
        continue;
      }
      final String user = _asTrimmedString(row['user']);
      if (user.isNotEmpty) {
        users.add(user);
      }
    }
    return users.toSet().toList(growable: false);
  }

  String? _extractBlockedField(DioException error) {
    final String payload = <String>[
      error.message ?? '',
      _toText(error.response?.data),
    ].join(' ');
    final RegExpMatch? match = RegExp(
      r'Field not permitted in query:\s*([a-zA-Z0-9_]+)',
      caseSensitive: false,
    ).firstMatch(payload);
    return match?.group(1);
  }

  Future<void> _traceRequest({
    required String stage,
    required String method,
    required String path,
    Map<String, dynamic>? queryParameters,
    Object? data,
  }) async {
    final String url = await _buildRequestUrl(
      path,
      queryParameters: method.toUpperCase() == 'GET' ? queryParameters : null,
    );
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      scope: _reportName,
      stage: stage,
      details: <String, dynamic>{
        'method': method,
        'url': url,
        'params': queryParameters,
        'body': data,
      },
    );
  }

  Future<void> _traceEvent({
    required String stage,
    Map<String, dynamic>? extra,
  }) async {
    appTraceInfo(
      _logger,
      AppTraceDomain.report,
      scope: _reportName,
      stage: stage,
      details: extra,
    );
  }

  Future<String> _buildRequestUrl(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final session = await _storageService.getSession();
    final String? preferredBaseUrl = await _storageService.getPreferredBaseUrl();
    final String baseUrl = (session?.baseUrl ?? preferredBaseUrl ?? '').trim();
    final Map<String, String> query = <String, String>{};
    queryParameters?.forEach((String key, dynamic value) {
      if (value != null) {
        query[key] = value.toString();
      }
    });

    if (baseUrl.isEmpty) {
      return Uri(
        path: path,
        queryParameters: query.isEmpty ? null : query,
      ).toString();
    }

    final Uri baseUri = Uri.parse(baseUrl);
    return baseUri.resolve(path).replace(
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  String _toText(dynamic value) {
    if (value == null) {
      return '';
    }
    if (value is String) {
      return value;
    }
    if (value is Map) {
      return value.values.map((dynamic entry) => entry.toString()).join(' ');
    }
    return value.toString();
  }

  String _payloadSnippet(dynamic value) {
    final String text = _toText(value).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 240) {
      return text;
    }
    return '${text.substring(0, 240)}...';
  }

  String _asTrimmedString(dynamic value) => value?.toString().trim() ?? '';

  bool _asBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    final String text = _asTrimmedString(value).toLowerCase();
    return text == '1' || text == 'true' || text == 'yes';
  }

  bool? _asNullableBool(dynamic value) {
    if (value == null) {
      return null;
    }
    return _asBool(value);
  }

  String? _firstNonEmpty(Iterable<String?> values) {
    for (final String? value in values) {
      if ((value ?? '').trim().isNotEmpty) {
        return value!.trim();
      }
    }
    return null;
  }

  AppException _toReportException(Object? error) {
    if (error is AppException) {
      return error;
    }
    if (error is DioException) {
      return AppException(
        message:
            extractUsefulServerMessage(error) ??
            'Unable to load the report from the server.',
        statusCode: error.response?.statusCode,
      );
    }
    return AppException(
      message: error?.toString() ?? 'Unable to load the report from the server.',
    );
  }
}

class _CachedAvailableBatchMetadataValue {
  _CachedAvailableBatchMetadataValue(this.value)
    : storedAt = DateTime.now();

  final FrappeReportMetadata value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _AvailableBatchRuntimeDefaults {
  const _AvailableBatchRuntimeDefaults({this.company});

  final String? company;
}

class _CachedAvailableBatchRuntimeDefaultsValue {
  _CachedAvailableBatchRuntimeDefaultsValue(this.value)
    : storedAt = DateTime.now();

  final _AvailableBatchRuntimeDefaults value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _CachedAvailableBatchCompanyOptionsValue {
  _CachedAvailableBatchCompanyOptionsValue(this.value)
    : storedAt = DateTime.now();

  final List<String> value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class _CachedAvailableBatchReportValue {
  _CachedAvailableBatchReportValue(this.result)
    : storedAt = DateTime.now();

  final FrappeReportResult result;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}
