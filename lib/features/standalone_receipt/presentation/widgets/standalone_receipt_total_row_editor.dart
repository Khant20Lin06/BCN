import 'package:flutter/material.dart';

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
                'Total ${index + 1}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove total',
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
                  decoration: const InputDecoration(
                    labelText: 'Label',
                    hintText: 'Grand Total',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: draft.valueController,
                  decoration: const InputDecoration(
                    labelText: 'Value',
                    hintText: 'MMK 10,800.00',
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
                title: const Text('Emphasize this row'),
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
