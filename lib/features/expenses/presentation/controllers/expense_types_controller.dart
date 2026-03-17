import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/frappe_api_client.dart';
import '../../domain/entities/expense_type_entity.dart';
import '../state/expense_types_state.dart';
import 'expense_api_providers.dart';

final expenseTypesControllerProvider =
    StateNotifierProvider<ExpenseTypesController, ExpenseTypesState>((Ref ref) {
      return ExpenseTypesController(
        apiClient: ref.watch(expenseApiClientProvider),
      );
    });

class ExpenseTypesController extends StateNotifier<ExpenseTypesState> {
  ExpenseTypesController({required FrappeApiClient apiClient})
    : _apiClient = apiClient,
      super(const ExpenseTypesState.initial());

  final FrappeApiClient _apiClient;

  static const List<List<String>> _fieldSets = <List<String>>[
    <String>['name', 'expense_type', 'disabled', 'modified'],
    <String>['name', 'expense_type', 'modified'],
    <String>['name', 'modified'],
  ];

  Future<void> loadExpenseTypes() async {
    state = state.copyWith(
      status: ExpenseTypesStatus.loading,
      clearError: true,
    );

    try {
      final List<ExpenseTypeEntity> rows = await _fetchExpenseTypes();
      final List<ExpenseTypeEntity> visible = _applySearch(rows, state.search);
      state = state.copyWith(
        status: visible.isEmpty
            ? ExpenseTypesStatus.empty
            : ExpenseTypesStatus.success,
        allItems: rows,
        visibleItems: visible,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(
        status: ExpenseTypesStatus.error,
        errorMessage: _toErrorMessage(error),
      );
    }
  }

  void onSearchChanged(String value) {
    final String normalized = value.trim();
    final List<ExpenseTypeEntity> visible = _applySearch(
      state.allItems,
      normalized,
    );
    state = state.copyWith(
      search: normalized,
      visibleItems: visible,
      status: visible.isEmpty
          ? ExpenseTypesStatus.empty
          : ExpenseTypesStatus.success,
      clearError: true,
    );
  }

  Future<List<ExpenseTypeEntity>> _fetchExpenseTypes() async {
    Object? lastError;

    for (final List<String> fields in _fieldSets) {
      try {
        final Map<String, dynamic> response = await _apiClient.get(
          '/api/resource/BCN Expense Type',
          queryParameters: <String, dynamic>{
            'fields': jsonEncode(fields),
            'order_by': 'modified desc',
            'limit_page_length': 500,
          },
        );
        final List<dynamic> data =
            (response['data'] as List<dynamic>?) ?? const <dynamic>[];
        return data
            .whereType<Map<String, dynamic>>()
            .map(_mapRow)
            .where(
              (ExpenseTypeEntity row) =>
                  row.displayName.isNotEmpty || row.id.isNotEmpty,
            )
            .toList(growable: false);
      } on DioException catch (error) {
        lastError = error;
      } catch (error) {
        lastError = error;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    return const <ExpenseTypeEntity>[];
  }

  ExpenseTypeEntity _mapRow(Map<String, dynamic> row) {
    final String id = (row['name'] as String? ?? '').trim();
    final String rawLabel = (row['expense_type'] as String? ?? id).trim();
    final String displayName = rawLabel.isEmpty ? id : rawLabel;
    final bool isEnabled = !_toBool(row['disabled']);

    return ExpenseTypeEntity(
      id: id,
      displayName: displayName,
      isEnabled: isEnabled,
    );
  }

  bool _toBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final String normalized = value.trim().toLowerCase();
      return normalized == '1' ||
          normalized == 'true' ||
          normalized == 'yes' ||
          normalized == 'enabled';
    }
    return false;
  }

  List<ExpenseTypeEntity> _applySearch(
    List<ExpenseTypeEntity> rows,
    String query,
  ) {
    if (query.isEmpty) {
      return rows;
    }
    final String normalized = query.toLowerCase();
    return rows.where((ExpenseTypeEntity row) {
      return row.displayName.toLowerCase().contains(normalized) ||
          row.id.toLowerCase().contains(normalized);
    }).toList(growable: false);
  }

  String _toErrorMessage(Object error) {
    if (error is DioException) {
      final dynamic data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final dynamic message = data['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
        final dynamic exception = data['exception'];
        if (exception is String && exception.trim().isNotEmpty) {
          return exception.trim();
        }
      }
    }
    return 'Failed to load expense types.';
  }
}
