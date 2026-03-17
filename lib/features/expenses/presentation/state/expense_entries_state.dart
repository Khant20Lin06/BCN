import '../../domain/entities/expense_entry_entity.dart';

enum ExpenseEntriesStatus { initial, loading, success, empty, error }

class ExpenseEntriesState {
  const ExpenseEntriesState({
    required this.status,
    required this.allItems,
    required this.visibleItems,
    required this.search,
    required this.errorMessage,
  });

  const ExpenseEntriesState.initial()
    : status = ExpenseEntriesStatus.initial,
      allItems = const <ExpenseEntryEntity>[],
      visibleItems = const <ExpenseEntryEntity>[],
      search = '',
      errorMessage = null;

  final ExpenseEntriesStatus status;
  final List<ExpenseEntryEntity> allItems;
  final List<ExpenseEntryEntity> visibleItems;
  final String search;
  final String? errorMessage;

  ExpenseEntriesState copyWith({
    ExpenseEntriesStatus? status,
    List<ExpenseEntryEntity>? allItems,
    List<ExpenseEntryEntity>? visibleItems,
    String? search,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExpenseEntriesState(
      status: status ?? this.status,
      allItems: allItems ?? this.allItems,
      visibleItems: visibleItems ?? this.visibleItems,
      search: search ?? this.search,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
