import 'app_receipt_form_input.dart';
import 'app_receipt_models.dart';

class AppReceiptFormMapper {
  const AppReceiptFormMapper();

  AppReceiptDocument map(AppReceiptFormInput input) {
    return AppReceiptDocument(
      title: input.title.trim(),
      subtitle: _normalizedNullable(input.subtitle),
      metadata: input.metadata
          .map(_mapMetaRow)
          .whereType<AppReceiptMetaRow>()
          .toList(growable: false),
      items: input.items
          .map(_mapItemRow)
          .whereType<AppReceiptItemRow>()
          .toList(growable: false),
      totals: input.totals
          .map(_mapTotalRow)
          .whereType<AppReceiptTotalRow>()
          .toList(growable: false),
      footerLines: input.footerLines
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false),
    );
  }

  AppReceiptMetaRow? _mapMetaRow(AppReceiptFormMetaInput input) {
    final String label = input.label.trim();
    final String value = input.value.trim();
    if (label.isEmpty || value.isEmpty) {
      return null;
    }
    return AppReceiptMetaRow(label: label, value: value);
  }

  AppReceiptItemRow? _mapItemRow(AppReceiptFormItemInput input) {
    final String title = input.title.trim();
    final String quantityLabel = input.quantityLabel.trim();
    final String amountLabel = input.amountLabel.trim();
    if (title.isEmpty || quantityLabel.isEmpty || amountLabel.isEmpty) {
      return null;
    }
    return AppReceiptItemRow(
      title: title,
      quantityLabel: quantityLabel,
      amountLabel: amountLabel,
      subtitle: _normalizedNullable(input.subtitle),
      detailLines: input.detailLines
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false),
    );
  }

  AppReceiptTotalRow? _mapTotalRow(AppReceiptFormTotalInput input) {
    final String label = input.label.trim();
    final String value = input.value.trim();
    if (label.isEmpty || value.isEmpty) {
      return null;
    }
    return AppReceiptTotalRow(
      label: label,
      value: value,
      emphasize: input.emphasize,
    );
  }

  String? _normalizedNullable(String? value) {
    final String normalized = (value ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }
}
