class ExpenseEntryFormDefaults {
  const ExpenseEntryFormDefaults({
    this.currency = '',
    this.paymentMode = '',
  });

  final String currency;
  final String paymentMode;
}

class ExpenseEntryFormLoadData {
  const ExpenseEntryFormLoadData({
    required this.fieldMap,
    required this.currencyOptions,
    required this.expenseTypeOptions,
    required this.paymentModeOptions,
    required this.defaultCurrency,
    required this.defaultPaymentMode,
    this.document,
  });

  final ExpenseEntryFieldMap fieldMap;
  final List<ExpenseEntrySelectableOption> currencyOptions;
  final List<ExpenseEntrySelectableOption> expenseTypeOptions;
  final List<ExpenseEntrySelectableOption> paymentModeOptions;
  final String defaultCurrency;
  final String defaultPaymentMode;
  final Map<String, dynamic>? document;
}

class ExpenseEntryPersistResult {
  const ExpenseEntryPersistResult({
    required this.id,
    required this.document,
  });

  final String id;
  final Map<String, dynamic> document;
}

class ExpenseEntrySelectableOptions {
  const ExpenseEntrySelectableOptions({
    required this.currency,
    required this.expenseTypes,
    required this.paymentModes,
  });

  final List<ExpenseEntrySelectableOption> currency;
  final List<ExpenseEntrySelectableOption> expenseTypes;
  final List<ExpenseEntrySelectableOption> paymentModes;
}

class ExpenseEntrySelectableOption {
  const ExpenseEntrySelectableOption({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;
}

class ExpenseEntryFieldMeta {
  const ExpenseEntryFieldMeta({
    required this.fieldName,
    required this.fieldType,
    required this.options,
  });

  final String fieldName;
  final String fieldType;
  final String options;
}

class ExpenseEntryFieldMap {
  const ExpenseEntryFieldMap({
    required this.amountField,
    required this.currencyField,
    required this.dateField,
    required this.expenseTypeField,
    required this.paymentModeField,
    required this.remarkField,
    required this.currencyMeta,
    required this.expenseTypeMeta,
    required this.paymentModeMeta,
  });

  final String amountField;
  final String currencyField;
  final String dateField;
  final String expenseTypeField;
  final String paymentModeField;
  final String? remarkField;
  final ExpenseEntryFieldMeta? currencyMeta;
  final ExpenseEntryFieldMeta? expenseTypeMeta;
  final ExpenseEntryFieldMeta? paymentModeMeta;
}
