import 'package:flutter/material.dart';

import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/domain/entities/session_entity.dart';
import '../../domain/entities/pop_models.dart';

enum PopReviewAction { saveDraft, submit }

class PopReviewSheet extends StatelessWidget {
  const PopReviewSheet({
    super.key,
    required this.cartEntries,
    required this.checkoutDraft,
    required this.session,
  });

  final List<PopCartEntry> cartEntries;
  final PopCheckoutDraft checkoutDraft;
  final SessionEntity? session;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final EdgeInsets insets = MediaQuery.viewInsetsOf(context);
    final double grandTotal = cartEntries.fold<double>(
      0,
      (double sum, PopCartEntry entry) => sum + entry.total,
    );
    final bool canSaveDraft = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.create,
    );
    final bool canSubmit = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.submit,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, insets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Review Purchase Invoice',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            _ReviewInfoTile(label: 'Supplier', value: checkoutDraft.supplier),
            _ReviewInfoTile(label: 'Company', value: checkoutDraft.company),
            _ReviewInfoTile(label: 'Warehouse', value: checkoutDraft.warehouse),
            _ReviewInfoTile(
              label: 'Posting Date',
              value: _formatDate(checkoutDraft.postingDate),
            ),
            _ReviewInfoTile(
              label: 'Due Date',
              value: _formatDate(checkoutDraft.dueDate),
            ),
            _ReviewInfoTile(label: 'Currency', value: checkoutDraft.currency),
            if (checkoutDraft.isPaid) ...<Widget>[
              _ReviewInfoTile(label: 'Is Paid', value: 'Yes'),
              _ReviewInfoTile(
                label: 'Mode of Payment',
                value: checkoutDraft.paymentMode,
              ),
              _ReviewInfoTile(
                label: 'Cash/Bank Account',
                value: checkoutDraft.cashBankAccount,
              ),
              _ReviewInfoTile(
                label: 'Paid Amount',
                value: NumberDisplay.amount(grandTotal),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Items',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ...cartEntries.map(
              (PopCartEntry entry) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.item.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Qty ${NumberDisplay.decimal(entry.qty)}  •  ${entry.uom}  •  Rate ${NumberDisplay.amount(entry.rate)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (entry.batchNo.trim().isNotEmpty)
                      Text(
                        'Batch: ${entry.batchNo}',
                        style: theme.textTheme.bodySmall,
                      ),
                    if (entry.serialNo.trim().isNotEmpty)
                      Text(
                        'Serial: ${entry.serialNo}',
                        style: theme.textTheme.bodySmall,
                      ),
                    if (entry.expiryDate.trim().isNotEmpty)
                      Text(
                        'Expiry: ${_formatDate(entry.expiryDate)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'Line Total: ${NumberDisplay.amount(entry.total)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Grand Total: ${NumberDisplay.amount(grandTotal)}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
            if (canSaveDraft)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(
                    PopReviewAction.saveDraft,
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Save Draft'),
                ),
              ),
            if (canSaveDraft && canSubmit) const SizedBox(height: 10),
            if (canSubmit)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    PopReviewAction.submit,
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Submit'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String raw) {
    final DateTime? parsed = AppDateFormat.parseFlexibleDate(raw.trim());
    if (parsed == null) {
      return raw.trim();
    }
    return AppDateFormat.formatDisplayDate(parsed);
  }
}

class _ReviewInfoTile extends StatelessWidget {
  const _ReviewInfoTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(child: Text(value.trim().isEmpty ? '-' : value)),
        ],
      ),
    );
  }
}
