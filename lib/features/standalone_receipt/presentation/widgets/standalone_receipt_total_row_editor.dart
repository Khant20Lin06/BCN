import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../models/standalone_receipt_draft.dart';

class StandaloneReceiptTotalRowEditor extends StatelessWidget {
  const StandaloneReceiptTotalRowEditor({
    super.key,
    required this.index,
    required this.draft,
    required this.onRemove,
  });

  final int index;
  final StandaloneReceiptTotalDraft draft;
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
                l10n.standaloneReceiptTotalNumberLabel(index + 1),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.removeTotalLabel,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: draft.labelController,
                  decoration: InputDecoration(
                    labelText: l10n.labelLabel,
                    hintText: l10n.grandTotalLabel,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: draft.valueController,
                  decoration: InputDecoration(
                    labelText: l10n.valueLabel,
                    hintText: l10n.standaloneReceiptSampleTotalValue,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ValueListenableBuilder<bool>(
            valueListenable: draft.emphasize,
            builder: (BuildContext context, bool emphasize, _) {
              return SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.emphasizeThisRowLabel),
                value: emphasize,
                onChanged: (bool value) => draft.emphasize.value = value,
              );
            },
          ),
        ],
      ),
    );
  }
}
