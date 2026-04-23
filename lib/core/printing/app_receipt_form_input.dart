class AppReceiptFormInput {
  const AppReceiptFormInput({
    required this.title,
    this.subtitle,
    this.metadata = const <AppReceiptFormMetaInput>[],
    this.items = const <AppReceiptFormItemInput>[],
    this.totals = const <AppReceiptFormTotalInput>[],
    this.footerLines = const <String>[],
  });

  final String title;
  final String? subtitle;
  final List<AppReceiptFormMetaInput> metadata;
  final List<AppReceiptFormItemInput> items;
  final List<AppReceiptFormTotalInput> totals;
  final List<String> footerLines;
}

class AppReceiptFormMetaInput {
  const AppReceiptFormMetaInput({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

class AppReceiptFormItemInput {
  const AppReceiptFormItemInput({
    required this.title,
    required this.quantityLabel,
    required this.amountLabel,
    this.subtitle,
    this.detailLines = const <String>[],
  });

  final String title;
  final String quantityLabel;
  final String amountLabel;
  final String? subtitle;
  final List<String> detailLines;
}

class AppReceiptFormTotalInput {
  const AppReceiptFormTotalInput({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;
}
