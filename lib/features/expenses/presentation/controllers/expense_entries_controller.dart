import 'dart:convert';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exception_mapper.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../../../core/network/frappe_api_client.dart';
import '../../../../core/network/frappe_document_action_service.dart';
import '../../../../core/utils/paginated.dart';
import '../../domain/entities/expense_entry_entity.dart';
import '../state/expense_entries_state.dart';
import 'expense_api_providers.dart';

final expenseEntriesControllerProvider =
    StateNotifierProvider<ExpenseEntriesController, ExpenseEntriesState>((
      Ref ref,
    ) {
      return ExpenseEntriesController(
        apiClient: ref.watch(expenseApiClientProvider),
      );
    });

class ExpenseEntriesController extends StateNotifier<ExpenseEntriesState> {
  static const String _doctypePath = '/api/resource/BCN Expense Entry';

  ExpenseEntriesController({required FrappeApiClient apiClient})
    : _apiClient = apiClient,
      _documentActionService = FrappeDocumentActionService(apiClient),
      super(const ExpenseEntriesState.initial());

  final FrappeApiClient _apiClient;
  final FrappeDocumentActionService _documentActionService;
  Timer? _searchDebounce;
  static const int _pageSize = 20;
  static const int _searchScanBatchSize = 100;
  int _nextOffset = 0;

  static const List<List<String>> _fieldSets = <List<String>>[
    <String>['name', 'status', 'docstatus', 'entry_date'],
    <String>['name', 'docstatus', 'entry_date'],
    <String>['name', 'status', 'docstatus', 'posting_date'],
    <String>['name', 'docstatus', 'posting_date'],
    <String>['name', 'status', 'docstatus', 'modified'],
  ];

  Future<void> loadEntries() async {
    _nextOffset = 0;
    state = state.copyWith(
      status: ExpenseEntriesStatus.loading,
      hasMore: true,
      isLoadingMore: false,
      clearError: true,
    );

    try {
      final Paginated<ExpenseEntryEntity> page = await _fetchVisibleEntriesPage(
        search: state.search,
        startOffset: 0,
      );
      _nextOffset = page.nextOffset;
      state = state.copyWith(
        status: page.items.isEmpty
            ? ExpenseEntriesStatus.empty
            : ExpenseEntriesStatus.success,
        allItems: page.items,
        visibleItems: page.items,
        hasMore: page.hasMore,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: ExpenseEntriesStatus.error,
        hasMore: false,
        isLoadingMore: false,
        errorMessage: _toErrorMessage(error),
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(search: value.trim(), clearError: true);
      unawaited(loadEntries());
    });
  }

  Future<void> loadMoreEntries() async {
    if (state.status == ExpenseEntriesStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final Paginated<ExpenseEntryEntity> page = await _fetchVisibleEntriesPage(
        search: state.search,
        startOffset: _nextOffset,
      );
      _nextOffset = page.nextOffset;
      final List<ExpenseEntryEntity> merged = <ExpenseEntryEntity>[
        ...state.visibleItems,
        ...page.items,
      ];
      state = state.copyWith(
        status: merged.isEmpty
            ? ExpenseEntriesStatus.empty
            : ExpenseEntriesStatus.success,
        allItems: merged,
        visibleItems: merged,
        hasMore: page.hasMore,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: state.visibleItems.isEmpty
            ? ExpenseEntriesStatus.error
            : ExpenseEntriesStatus.success,
        isLoadingMore: false,
        errorMessage: _toErrorMessage(error),
      );
    }
  }

  void markSubmitted(String id) {
    final String normalizedId = id.trim();
    if (normalizedId.isEmpty) {
      return;
    }

    List<ExpenseEntryEntity> apply(
      List<ExpenseEntryEntity> items,
    ) {
      return items.map((ExpenseEntryEntity item) {
        if (item.id != normalizedId) {
          return item;
        }
        return ExpenseEntryEntity(
          id: item.id,
          status: 'Submitted',
          entryDate: item.entryDate,
          docstatus: 1,
        );
      }).toList(growable: false);
    }

    state = state.copyWith(
      allItems: apply(state.allItems),
      visibleItems: apply(state.visibleItems),
    );
  }

  Future<Failure?> cancelEntry(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: _doctypePath,
        id: id,
        action: 'cancel',
        fetchDocument: _fetchExpenseEntryDoc,
      );
      await loadEntries();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not cancel this Expense Entry. It may be linked to other submitted records.',
      );
    }
  }

  Future<Failure?> submitEntry(String id) async {
    try {
      await _documentActionService.applyDocAction(
        resourcePath: _doctypePath,
        id: id,
        action: 'submit',
        fetchDocument: _fetchExpenseEntryDoc,
      );
      await loadEntries();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not submit this Expense Entry. Please review the submitted fields.',
      );
    }
  }

  Future<Failure?> deleteEntry(String id) async {
    try {
      await _documentActionService.deleteDocument(
        resourcePath: _doctypePath,
        id: id,
      );
      await loadEntries();
      return null;
    } catch (error) {
      return _toFailure(
        error,
        fallbackMessage:
            'ERPNext could not delete this Expense Entry. Only draft or cancelled entries can be deleted.',
      );
    }
  }

  Future<Paginated<ExpenseEntryEntity>> _fetchVisibleEntriesPage({
    required String search,
    required int startOffset,
  }) async {
    final String normalizedSearch = search.trim();
    if (normalizedSearch.isEmpty) {
      return _fetchEntriesPage(offset: startOffset, limit: _pageSize);
    }

    int offset = startOffset;
    bool hasMore = true;
    final List<ExpenseEntryEntity> matches = <ExpenseEntryEntity>[];

    while (hasMore && matches.length < _pageSize) {
      final Paginated<ExpenseEntryEntity> page = await _fetchEntriesPage(
        offset: offset,
        limit: _searchScanBatchSize,
      );
      matches.addAll(_applySearch(page.items, normalizedSearch));
      offset = page.nextOffset;
      hasMore = page.hasMore;
      if (page.items.isEmpty) {
        break;
      }
    }

    return Paginated<ExpenseEntryEntity>(
      items: matches,
      hasMore: hasMore,
      nextOffset: offset,
    );
  }

  Future<Paginated<ExpenseEntryEntity>> _fetchEntriesPage({
    required int offset,
    required int limit,
  }) async {
    Object? lastError;

    for (final List<String> fields in _fieldSets) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/resource/BCN Expense Entry',
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(fields),
            'order_by': 'modified desc',
            'limit_start': offset,
            'limit_page_length': limit,
          },
        );
        final List<dynamic> data =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        final List<ExpenseEntryEntity> items = data
            .whereType<Map<String, dynamic>>()
            .map(_mapRow)
            .where((ExpenseEntryEntity row) => row.id.isNotEmpty)
            .toList(growable: false);
        return Paginated<ExpenseEntryEntity>(
          items: items,
          hasMore: items.length == limit,
          nextOffset: offset + items.length,
        );
      } on DioException catch (error) {
        lastError = error;
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    return Paginated<ExpenseEntryEntity>(
      items: const <ExpenseEntryEntity>[],
      hasMore: false,
      nextOffset: offset,
    );
  }

  ExpenseEntryEntity _mapRow(Map<String, dynamic> row) {
    final String id = (row['name'] as String? ?? '').trim();
    final String status = _normalizeStatus(row);
    final String entryDate = _extractDate(row);
    final int docstatus = _toInt(row['docstatus']) ?? 0;

    return ExpenseEntryEntity(
      id: id,
      status: status,
      entryDate: entryDate,
      docstatus: docstatus,
    );
  }

  String _normalizeStatus(Map<String, dynamic> row) {
    final dynamic docstatus = row['docstatus'];
    if (docstatus is num) {
      switch (docstatus.toInt()) {
        case 1:
          return 'Submitted';
        case 2:
          return 'Cancelled';
        default:
          break;
      }
    }

    final String explicitStatus = (row['status'] as String? ?? '').trim();
    if (explicitStatus.isNotEmpty) {
      return explicitStatus;
    }
    return 'Draft';
  }

  String _extractDate(Map<String, dynamic> row) {
    final String raw =
        (row['entry_date'] as String? ?? row['posting_date'] as String? ?? '')
            .trim();
    if (raw.isEmpty) {
      return '-';
    }
    if (raw.length >= 10) {
      return raw.substring(0, 10);
    }
    return raw;
  }

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  List<ExpenseEntryEntity> _applySearch(
    List<ExpenseEntryEntity> rows,
    String query,
  ) {
    if (query.isEmpty) {
      return rows;
    }
    final String normalized = query.toLowerCase();
    return rows.where((ExpenseEntryEntity row) {
      return row.id.toLowerCase().contains(normalized) ||
          row.entryDate.toLowerCase().contains(normalized);
    }).toList(growable: false);
  }

  String _toErrorMessage(Object error) {
    return extractUsefulServerMessage(error) ??
        'Failed to load expense entries.';
  }

  Failure _toFailure(Object error, {String? fallbackMessage}) {
    final Failure failure = error is Failure
        ? error
        : mapExceptionToFailure(error);

    final String? exactMessage = extractUsefulServerMessage(error);
    if (exactMessage != null) {
      return copyFailureWithMessage(failure, exactMessage);
    }

    if (isGenericServerMessage(failure.message) &&
        (failure is ServerFailure ||
            failure is ValidationFailure ||
            failure is UnknownFailure)) {
      return ValidationFailure(
        message:
            fallbackMessage ??
            'ERPNext rejected the Expense Entry request.',
      );
    }
    return failure;
  }

  Future<Map<String, dynamic>> _fetchExpenseEntryDoc(String id) async {
    final Map<String, dynamic> json = await _apiClient.get(
      '$_doctypePath/${Uri.encodeComponent(id)}',
    );
    return (json['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
