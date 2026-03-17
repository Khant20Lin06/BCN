class ExpenseTypeEntity {
  const ExpenseTypeEntity({
    required this.id,
    required this.displayName,
    required this.isEnabled,
  });

  final String id;
  final String displayName;
  final bool isEnabled;
}
