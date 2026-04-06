import '../../domain/entities/expense_entry_entity.dart';

enum ExpenseEntriesStatus { initial, loading, success, empty, error }

class ExpenseEntriesState {
  const ExpenseEntriesState({
    required this.status,
    required this.allItems,
    required this.visibleItems,
    required this.search,
    required this.hasMore,
    required this.isLoadingMore,
    required this.errorMessage,
  });

  const ExpenseEntriesState.initial()
    : status = ExpenseEntriesStatus.initial,
      allItems = const <ExpenseEntryEntity>[],
      visibleItems = const <ExpenseEntryEntity>[],
      search = '',
      hasMore = true,
      isLoadingMore = false,
      errorMessage = null;

  final ExpenseEntriesStatus status;
  final List<ExpenseEntryEntity> allItems;
  final List<ExpenseEntryEntity> visibleItems;
  final String search;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  ExpenseEntriesState copyWith({
    ExpenseEntriesStatus? status,
    List<ExpenseEntryEntity>? allItems,
    List<ExpenseEntryEntity>? visibleItems,
    String? search,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExpenseEntriesState(
      status: status ?? this.status,
      allItems: allItems ?? this.allItems,
      visibleItems: visibleItems ?? this.visibleItems,
      search: search ?? this.search,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
