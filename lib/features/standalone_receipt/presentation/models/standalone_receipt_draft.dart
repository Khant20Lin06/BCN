import 'package:flutter/material.dart';

import '../../../../core/printing/app_receipt_form_input.dart';

class StandaloneReceiptMetaDraft {
  StandaloneReceiptMetaDraft({
    String label = '',
    String value = '',
  }) : labelController = TextEditingController(text: label),
       valueController = TextEditingController(text: value);

  final TextEditingController labelController;
  final TextEditingController valueController;

  AppReceiptFormMetaInput toInput() {
    return AppReceiptFormMetaInput(
      label: labelController.text,
      value: valueController.text,
    );
  }

  void dispose() {
    labelController.dispose();
    valueController.dispose();
  }
}

class StandaloneReceiptItemDraft {
  StandaloneReceiptItemDraft({
    String title = '',
    String quantityLabel = '',
    String amountLabel = '',
    String subtitle = '',
    String details = '',
  }) : titleController = TextEditingController(text: title),
       quantityController = TextEditingController(text: quantityLabel),
       amountController = TextEditingController(text: amountLabel),
       subtitleController = TextEditingController(text: subtitle),
       detailsController = TextEditingController(text: details);

  final TextEditingController titleController;
  final TextEditingController quantityController;
  final TextEditingController amountController;
  final TextEditingController subtitleController;
  final TextEditingController detailsController;

  AppReceiptFormItemInput toInput() {
    return AppReceiptFormItemInput(
      title: titleController.text,
      quantityLabel: quantityController.text,
      amountLabel: amountController.text,
      subtitle: subtitleController.text,
      detailLines: detailsController.text
          .split('\n')
          .map((String line) => line.trim())
          .where((String line) => line.isNotEmpty)
          .toList(growable: false),
    );
  }

  void dispose() {
    titleController.dispose();
    quantityController.dispose();
    amountController.dispose();
    subtitleController.dispose();
    detailsController.dispose();
  }
}

class StandaloneReceiptTotalDraft {
  StandaloneReceiptTotalDraft({
    String label = '',
    String value = '',
    bool emphasize = false,
  }) : labelController = TextEditingController(text: label),
       valueController = TextEditingController(text: value),
       emphasize = ValueNotifier<bool>(emphasize);

  final TextEditingController labelController;
  final TextEditingController valueController;
  final ValueNotifier<bool> emphasize;

  AppReceiptFormTotalInput toInput() {
    return AppReceiptFormTotalInput(
      label: labelController.text,
      value: valueController.text,
      emphasize: emphasize.value,
    );
  }

  void dispose() {
    labelController.dispose();
    valueController.dispose();
    emphasize.dispose();
  }
}
