import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';

class PurchaseInvoiceDetailPage extends ConsumerWidget {
  const PurchaseInvoiceDetailPage({super.key, required this.purchaseInvoiceId});

  final String purchaseInvoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.delete,
    );

    final AsyncValue<PurchaseInvoiceEntity> purchaseInvoiceAsync = ref.watch(
      purchaseInvoiceDetailProvider(purchaseInvoiceId),
    );

    return purchaseInvoiceAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stackTrace) => AppLoadErrorReporter(
        message: error.toString(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(error.toString()),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () => ref.invalidate(
                    purchaseInvoiceDetailProvider(purchaseInvoiceId),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (PurchaseInvoiceEntity purchaseInvoice) {
        final bool canEditDraft = canWrite && purchaseInvoice.isDraft;
        final bool canDeleteDraft = canDelete && purchaseInvoice.isDraft;
        return Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Purchase Invoice Detail',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canEditDraft)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final bool? changed = await context.push<bool>(
                          '/purchase-invoices/${Uri.encodeComponent(purchaseInvoice.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(
                            purchaseInvoiceDetailProvider(purchaseInvoice.id),
                          );
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (!purchaseInvoice.isDraft)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Submitted purchase invoices are read-only. Cancel the document in ERPNext before editing or deleting it.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).colorScheme.primaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            purchaseInvoice.id,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            purchaseInvoice.supplier.isEmpty
                                ? '-'
                                : purchaseInvoice.supplier,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _statusColor(
                                purchaseInvoice.status,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              purchaseInvoice.status.isEmpty
                                  ? 'Draft'
                                  : purchaseInvoice.status,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: _statusColor(purchaseInvoice.status),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ReadOnlyField(
                      label: 'Supplier',
                      value: purchaseInvoice.supplier,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Company',
                      value: purchaseInvoice.company,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Posting Date',
                      value: _formatDate(purchaseInvoice.postingDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Due Date',
                      value: _formatDate(purchaseInvoice.dueDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Currency',
                      value: purchaseInvoice.currency,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Warehouse',
                      value: purchaseInvoice.warehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Status',
                      value: purchaseInvoice.status,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Grand Total',
                      value:
                          '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Creation',
                      value: _formatDateTime(purchaseInvoice.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Modified',
                      value: _formatDateTime(purchaseInvoice.modified),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Items',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (purchaseInvoice.items.isEmpty)
                      Text(
                        'No items found.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      )
                    else
                      ...purchaseInvoice.items.map(
                        (PurchaseInvoiceLineEntity line) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  line.itemCode,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 8),
                                Text('Qty ${NumberDisplay.decimal(line.qty)}'),
                                Text(
                                  'Rate ${NumberDisplay.amount(line.rate ?? 0)}',
                                ),
                                if ((line.warehouse ?? '').trim().isNotEmpty)
                                  Text('Warehouse ${line.warehouse!.trim()}'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (canDeleteDraft)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, purchaseInvoice),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete Purchase Invoice'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Purchase Invoice'),
          content: Text('Delete ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final failure = await ref
        .read(purchaseInvoicesControllerProvider.notifier)
        .deletePurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Purchase Invoice deleted.');
      context.pop();
      return;
    }

    context.showAppFailure(failure);
  }

  static Color _statusColor(String status) {
    switch (status.trim().toLowerCase()) {
      case 'submitted':
      case 'paid':
        return Colors.green.shade700;
      case 'cancelled':
      case 'canceled':
        return Colors.red.shade700;
      default:
        return Colors.blue.shade800;
    }
  }

  static String _formatDate(DateTime? value) {
    if (value == null) {
      return '-';
    }
    return DateFormat('yyyy-MM-dd').format(value.toLocal());
  }

  static String _formatDateTime(DateTime? value) {
    if (value == null) {
      return '-';
    }
    return DateFormat('yyyy-MM-dd HH:mm').format(value.toLocal());
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.35,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Text(value.trim().isEmpty ? '-' : value.trim()),
        ),
      ],
    );
  }
}
