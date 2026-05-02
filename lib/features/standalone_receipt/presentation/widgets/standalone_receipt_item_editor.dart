import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../models/standalone_receipt_draft.dart';

class StandaloneReceiptItemEditor extends StatelessWidget {
  const StandaloneReceiptItemEditor({
    super.key,
    required this.index,
    required this.draft,
    required this.onRemove,
  });

  final int index;
  final StandaloneReceiptItemDraft draft;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                l10n.standaloneReceiptItemNumberLabel(index + 1),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.removeItemLabel,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          TextField(
            controller: draft.titleController,
            decoration: InputDecoration(
              labelText: l10n.itemNameLabel,
              hintText: l10n.standaloneReceiptSampleItemTitle,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: draft.quantityController,
                  decoration: InputDecoration(
                    labelText: l10n.qtyLineLabel,
                    hintText: l10n.standaloneReceiptSampleQuantityLabel,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: draft.amountController,
                  decoration: InputDecoration(
                    labelText: l10n.amountLineLabel,
                    hintText: l10n.standaloneReceiptSampleAmountValue,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draft.subtitleController,
            decoration: InputDecoration(
              labelText: l10n.subtitleLabel,
              hintText: l10n.standaloneReceiptSampleItemSubtitle,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draft.detailsController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: l10n.detailLinesLabel,
              hintText: l10n.standaloneReceiptDetailLinesHint,
            ),
          ),
        ],
      ),
    );
  }
}
