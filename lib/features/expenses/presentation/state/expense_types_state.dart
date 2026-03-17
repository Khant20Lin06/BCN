import '../../domain/entities/expense_type_entity.dart';

enum ExpenseTypesStatus { initial, loading, success, empty, error }

class ExpenseTypesState {
  const ExpenseTypesState({
    required this.status,
    required this.allItems,
    required this.visibleItems,
    required this.search,
    required this.errorMessage,
  });

  const ExpenseTypesState.initial()
    : status = ExpenseTypesStatus.initial,
      allItems = const <ExpenseTypeEntity>[],
      visibleItems = const <ExpenseTypeEntity>[],
      search = '',
      errorMessage = null;

  final ExpenseTypesStatus status;
  final List<ExpenseTypeEntity> allItems;
  final List<ExpenseTypeEntity> visibleItems;
  final String search;
  final String? errorMessage;

  ExpenseTypesState copyWith({
    ExpenseTypesStatus? status,
    List<ExpenseTypeEntity>? allItems,
    List<ExpenseTypeEntity>? visibleItems,
    String? search,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExpenseTypesState(
      status: status ?? this.status,
      allItems: allItems ?? this.allItems,
      visibleItems: visibleItems ?? this.visibleItems,
      search: search ?? this.search,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
