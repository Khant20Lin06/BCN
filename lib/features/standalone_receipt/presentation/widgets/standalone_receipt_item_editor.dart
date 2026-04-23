import 'package:flutter/material.dart';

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
                'Item ${index + 1}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove item',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          TextField(
            controller: draft.titleController,
            decoration: const InputDecoration(
              labelText: 'Item name',
              hintText: 'Spicy noodles',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: draft.quantityController,
                  decoration: const InputDecoration(
                    labelText: 'Qty label',
                    hintText: 'Qty 2 Nos',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: draft.amountController,
                  decoration: const InputDecoration(
                    labelText: 'Amount label',
                    hintText: 'MMK 4,000.00',
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draft.subtitleController,
            decoration: const InputDecoration(
              labelText: 'Subtitle',
              hintText: 'Unit MMK 2,000.00',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: draft.detailsController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Detail lines',
              hintText: 'One line per detail\nBatch B-001\nCashier: Shop1',
            ),
          ),
        ],
      ),
    );
  }
}
