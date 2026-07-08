import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/dio_factory.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../domain/entities/batch_entity.dart';
import '../state/batches_state.dart';

final batchesApiClientProvider = Provider<FrappeApiClient>((Ref ref) {
  return FrappeApiClient(
    storageService: ref.watch(secureStorageServiceProvider),
    dioFactory: DioFactory(ref.watch(appLoggerProvider)),
  );
});

final batchesControllerProvider =
    StateNotifierProvider<BatchesController, BatchesState>((Ref ref) {
      return BatchesController(ref.watch(batchesApiClientProvider));
    });

final batchDetailProvider = FutureProvider.family<BatchEntity, String>((
  Ref ref,
  String id,
) async {
  return ref.watch(batchesControllerProvider.notifier).getBatchDetail(id);
});

class BatchesController extends StateNotifier<BatchesState> {
  BatchesController(this._apiClient) : super(const BatchesState.initial());

  static const String _searchLinkPath =
      '/api/method/frappe.desk.search.search_link';

  final FrappeApiClient _apiClient;
  Timer? _searchDebounce;

  Future<void> loadBatches({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(status: BatchesStatus.loading, errorMessage: null);

    try {
      final Map<String, dynamic> json = await _getWithFieldFallback(
        path: ApiConstants.batchPath,
        fields: ApiConstants.batchFields,
        queryParameters: <String, dynamic>{
          'order_by': 'modified desc',
          'limit_page_length': 200,
          ..._searchParams(state.searchQuery),
        },
      );

      final List<dynamic> raw = (json['data'] as List<dynamic>?) ?? <dynamic>[];
      final List<BatchEntity> batches = raw
          .whereType<Map<String, dynamic>>()
          .map(_mapBatch)
          .toList(growable: false);

      state = state.copyWith(
        status: batches.isEmpty ? BatchesStatus.empty : BatchesStatus.success,
        batches: batches,
      );
    } catch (error) {
      state = state.copyWith(
        status: BatchesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadBatches(resetSearch: false));
    });
  }

  Future<BatchEntity> getBatchDetail(String id) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: '${ApiConstants.batchPath}/${Uri.encodeComponent(id)}',
      fields: ApiConstants.batchFields,
    );
    final Map<String, dynamic> data =
        (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return _mapBatch(data);
  }

  Future<List<BatchItemOption>> fetchItemOptions({String query = ''}) async {
    final String normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return fetchInitialItemOptions();
    }

    final Map<String, dynamic> json = await _apiClient.get(
      _searchLinkPath,
      queryParameters: <String, dynamic>{
        'doctype': 'Item',
        'txt': normalizedQuery,
        'page_length': 20,
        'reference_doctype': 'Batch',
        'ignore_user_permissions': 0,
        'query': 'erpnext.controllers.queries.item_query',
        'filters': jsonEncode(<String, dynamic>{
          'disabled': 0,
          'has_batch_no': 1,
        }),
      },
    );

    final List<_SearchLinkCandidate> candidates = _parseSearchLinkCandidates(
      json,
    );
    if (candidates.isEmpty) {
      return const <BatchItemOption>[];
    }

    final List<String> identifiers = candidates
        .map((_SearchLinkCandidate candidate) => candidate.value.trim())
        .where((String value) => value.isNotEmpty)
        .toSet()
        .toList(growable: false);

    final List<BatchItemOption> resolved = await _fetchItemOptionsByIds(
      identifiers,
    );
    if (resolved.isNotEmpty) {
      return resolved;
    }

    return const <BatchItemOption>[];
  }

  Future<List<BatchItemOption>> fetchInitialItemOptions({int limit = 20}) async {
    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.itemPath,
      fields: const <String>['name', 'item_code', 'item_name'],
      queryParameters: <String, dynamic>{
        'order_by': 'item_name asc',
        'limit_page_length': limit.clamp(1, 100),
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'disabled', '=', 0],
          <dynamic>['Item', 'has_batch_no', '=', 1],
        ]),
      },
    );
    return _mapItemOptionsFromRows(
      (json['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
  }

  Future<List<BatchItemOption>> _fetchItemOptionsByIds(List<String> ids) async {
    if (ids.isEmpty) {
      return const <BatchItemOption>[];
    }

    final Map<String, dynamic> json = await _getWithFieldFallback(
      path: ApiConstants.itemPath,
      fields: const <String>['name', 'item_code', 'item_name'],
      queryParameters: <String, dynamic>{
        'filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'disabled', '=', 0],
          <dynamic>['Item', 'has_batch_no', '=', 1],
        ]),
        'or_filters': jsonEncode(<List<dynamic>>[
          <dynamic>['Item', 'name', 'in', ids],
          <dynamic>['Item', 'item_code', 'in', ids],
        ]),
        'limit_page_length': ids.length * 2,
        'order_by': 'modified desc',
      },
    );

    final List<BatchItemOption> resolved = _mapItemOptionsFromRows(
      (json['data'] as List<dynamic>?) ?? const <dynamic>[],
    );
    final Map<String, BatchItemOption> byId = <String, BatchItemOption>{
      for (final BatchItemOption option in resolved) option.value: option,
    };

    return ids
        .map((String id) => byId[id])
        .whereType<BatchItemOption>()
        .toList(growable: false);
  }

  List<BatchItemOption> _mapItemOptionsFromRows(List<dynamic> raw) {
    final Map<String, BatchItemOption> byId = <String, BatchItemOption>{};
    for (final Map<String, dynamic> row in raw.whereType<Map<String, dynamic>>()) {
      final String id = (row['name'] as String? ?? '').trim();
      final String itemCode = (row['item_code'] as String? ?? '').trim();
      final String itemName = (row['item_name'] as String? ?? '').trim();
      if (id.isEmpty) {
        continue;
      }
      final String lead = itemCode.isNotEmpty ? itemCode : id;
      final String label = itemName.isNotEmpty && itemName != lead
          ? '$lead - $itemName'
          : lead;
      byId[id] = BatchItemOption(value: id, label: label);
    }

    final List<BatchItemOption> options = byId.values.toList(growable: false);
    options.sort(
      (BatchItemOption a, BatchItemOption b) =>
          a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    return options;
  }

  List<_SearchLinkCandidate> _parseSearchLinkCandidates(Map<String, dynamic> json) {
    final dynamic root =
        json['message'] ?? json['results'] ?? json['data'] ?? <dynamic>[];
    final List<dynamic> raw = root is List ? root : <dynamic>[];
    final Set<String> seen = <String>{};
    final List<_SearchLinkCandidate> candidates = <_SearchLinkCandidate>[];

    for (final dynamic row in raw) {
      String value = '';
      String label = '';

      if (row is Map<String, dynamic>) {
        value = (row['value'] as String? ?? row['name'] as String? ?? '').trim();
        label = _stripHtml(
          (row['label'] as String? ??
                  row['description'] as String? ??
                  row['value'] as String? ??
                  row['name'] as String? ??
                  '')
              .trim(),
        );
      } else if (row is List && row.isNotEmpty) {
        value = '${row.first}'.trim();
        if (row.length > 1) {
          label = _stripHtml('${row[1]}'.trim());
        }
      }

      if (value.isEmpty || !seen.add(value.toLowerCase())) {
        continue;
      }

      candidates.add(
        _SearchLinkCandidate(
          value: value,
          label: label.isEmpty ? value : label,
        ),
      );
    }

    return candidates;
  }

  String _stripHtml(String value) {
    return value.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  Future<Failure?> createBatch({
    required String batchId,
    required String item,
    required String manufacturingDate,
    required String expiryDate,
  }) async {
    try {
      await _apiClient.post(
        ApiConstants.batchPath,
        data: <String, dynamic>{
          'batch_id': batchId.trim(),
          'item': item.trim(),
          if (manufacturingDate.trim().isNotEmpty)
            'manufacturing_date': manufacturingDate.trim(),
          if (expiryDate.trim().isNotEmpty) 'expiry_date': expiryDate.trim(),
        },
      );
      await loadBatches(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateBatch({
    required String id,
    required String manufacturingDate,
    required String expiryDate,
  }) async {
    try {
      final String normalizedManufacturingDate = manufacturingDate.trim();
      final String normalizedExpiryDate = expiryDate.trim();
      await _apiClient.put(
        '${ApiConstants.batchPath}/${Uri.encodeComponent(id)}',
        data: <String, dynamic>{
          'manufacturing_date': normalizedManufacturingDate.isEmpty
              ? null
              : normalizedManufacturingDate,
          'expiry_date': normalizedExpiryDate.isEmpty
              ? null
              : normalizedExpiryDate,
        },
      );
      await loadBatches(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteBatch(String id) async {
    try {
      await _apiClient.delete(
        '${ApiConstants.batchPath}/${Uri.encodeComponent(id)}',
      );
      await loadBatches(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _searchParams(String search) {
    final String value = search.trim();
    if (value.isEmpty) {
      return const <String, dynamic>{};
    }
    return <String, dynamic>{
      'or_filters': jsonEncode(<List<dynamic>>[
        <dynamic>['Batch', 'name', 'like', '%$value%'],
        <dynamic>['Batch', 'batch_id', 'like', '%$value%'],
        <dynamic>['Batch', 'item', 'like', '%$value%'],
      ]),
    };
  }

  Future<Map<String, dynamic>> _getWithFieldFallback({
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
        return await _apiClient.get(path, queryParameters: params);
      } on DioException catch (error) {
        final String? blockedField = _extractBlockedField(error);
        if (blockedField == null) {
          rethrow;
        }
        if (activeFields.remove(blockedField)) {
          continue;
        }
        if (orderBy != null &&
            orderBy.isNotEmpty &&
            orderBy.toLowerCase().contains(blockedField.toLowerCase())) {
          orderBy = 'modified desc';
          continue;
        }
        rethrow;
      }
    }
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }
}

class BatchItemOption {
  const BatchItemOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _SearchLinkCandidate {
  const _SearchLinkCandidate({required this.value, required this.label});

  final String value;
  final String label;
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

String _toText(dynamic value) {
  if (value == null) {
    return '';
  }
  if (value is String) {
    return value;
  }
  if (value is Map) {
    return value.values.map((dynamic e) => e.toString()).join(' ');
  }
  return value.toString();
}

BatchEntity _mapBatch(Map<String, dynamic> data) {
  return BatchEntity(
    id: (data['name'] as String? ?? '').trim(),
    batchId: (data['batch_id'] as String? ?? '').trim(),
    item: (data['item'] as String? ?? '').trim(),
    manufacturingDate: _toDate(data['manufacturing_date']),
    expiryDate: _toDate(data['expiry_date']),
    creation: _toDate(data['creation']),
    modified: _toDate(data['modified']),
  );
}

DateTime? _toDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }
  if (value is! String) {
    return null;
  }
  final String normalized = value.trim();
  if (normalized.isEmpty) {
    return null;
  }
  return DateTime.tryParse(normalized) ??
      DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
}
