import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../models/standalone_receipt_draft.dart';

class StandaloneReceiptMetaRowEditor extends StatelessWidget {
  const StandaloneReceiptMetaRowEditor({
    super.key,
    required this.index,
    required this.draft,
    required this.onRemove,
  });

  final int index;
  final StandaloneReceiptMetaDraft draft;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.standaloneReceiptRowNumberLabel(index + 1),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.removeRowLabel,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          TextField(
            controller: draft.labelController,
            decoration: InputDecoration(
              labelText: l10n.labelLabel,
              hintText: l10n.salesInvoiceLabel,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draft.valueController,
            decoration: InputDecoration(
              labelText: l10n.valueLabel,
              hintText: l10n.standaloneReceiptSampleInvoiceValue,
            ),
          ),
        ],
      ),
    );
  }
}
