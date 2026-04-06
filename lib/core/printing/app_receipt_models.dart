class AppReceiptDocument {
  const AppReceiptDocument({
    required this.title,
    this.subtitle,
    this.metadata = const <AppReceiptMetaRow>[],
    this.items = const <AppReceiptItemRow>[],
    this.totals = const <AppReceiptTotalRow>[],
    this.footerLines = const <String>[],
  });

  final String title;
  final String? subtitle;
  final List<AppReceiptMetaRow> metadata;
  final List<AppReceiptItemRow> items;
  final List<AppReceiptTotalRow> totals;
  final List<String> footerLines;
}

class AppReceiptMetaRow {
  const AppReceiptMetaRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;
}

class AppReceiptItemRow {
  const AppReceiptItemRow({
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

class AppReceiptTotalRow {
  const AppReceiptTotalRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;
}
