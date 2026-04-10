import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';
import '../widgets/purchase_invoice_payment_sheet.dart';

class PurchaseInvoiceDetailPage extends ConsumerWidget {
  const PurchaseInvoiceDetailPage({super.key, required this.purchaseInvoiceId});

  final String purchaseInvoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider).session;
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.create,
    );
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
    final bool canSubmit = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.submit,
    );
    final bool canCancel = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.cancel,
    );
    final bool canAmend = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.amend,
    );
    final bool canReturn = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.create,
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
        final bool canSubmitInvoice = canSubmit && purchaseInvoice.isDraft;
        final bool canCancelInvoice = canCancel && purchaseInvoice.isSubmitted;
        final bool canAmendInvoice =
            canCreate && canAmend && purchaseInvoice.isCancelled;
        final bool canDeleteInvoice =
            canDelete && purchaseInvoice.canDeleteDirectly;
        final bool canCreateReturnInvoice =
            canReturn && purchaseInvoice.canCreateReturn;
        final bool canPayInvoice = canCreate && purchaseInvoice.canPayNow;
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
                      label: 'Is Paid',
                      value: purchaseInvoice.isPaid ? 'Yes' : 'No',
                    ),
                    if (purchaseInvoice.isReturn ||
                        purchaseInvoice.returnAgainst.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Is Return (Debit Note)',
                        value: purchaseInvoice.isReturn ? 'Yes' : 'No',
                      ),
                    ],
                    if (purchaseInvoice.returnAgainst.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Return Against',
                        value: purchaseInvoice.returnAgainst,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.paymentMode.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Mode of Payment',
                        value: purchaseInvoice.paymentMode,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.cashBankAccount.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Cash/Bank Account',
                        value: purchaseInvoice.cashBankAccount,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.paymentAmount != null) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Payment Amount',
                        value:
                            '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.paymentAmount ?? purchaseInvoice.grandTotal)}',
                      ),
                    ],
                    const SizedBox(height: 14),
                    _PurchaseInvoiceStatusField(
                      label: 'Status',
                      status: purchaseInvoice.statusLabel,
                    ),
                    if (purchaseInvoice.amendedFrom.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Amended From',
                        value: purchaseInvoice.amendedFrom,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Grand Total',
                      value:
                          '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                    ),
                    if (purchaseInvoice.resolvedOutstandingAmount > 0) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: 'Outstanding Amount',
                        value:
                            '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.resolvedOutstandingAmount)}',
                      ),
                    ],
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
                        (PurchaseInvoiceLineEntity line) {
                          final String batchNo = line.batchNo.trim();
                          final String serialNo = line.serialNo.trim();
                          final String expiryDate = line.expiryDate == null
                              ? ''
                              : AppDateFormat.formatDisplayDate(
                                  line.expiryDate,
                                );
                          final String uom = line.uom.trim();
                          final String warehouse =
                              (line.warehouse ?? '').trim();
                          return Padding(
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
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Qty ${NumberDisplay.decimal(line.qty)}',
                                  ),
                                  Text(
                                    'Rate ${NumberDisplay.amount(line.rate ?? 0)}',
                                  ),
                                  if (uom.isNotEmpty) Text('UOM $uom'),
                                  if (warehouse.isNotEmpty)
                                    Text('Warehouse $warehouse'),
                                  if (batchNo.isNotEmpty)
                                    Text('Batch No $batchNo'),
                                  if (serialNo.isNotEmpty)
                                    Text('Serial No $serialNo'),
                                  if (expiryDate.isNotEmpty)
                                    Text('Expiry Date $expiryDate'),
                                ],
                              ),
                            ),
                          );
                        },
                    ),
                    const SizedBox(height: 12),
                    if (canSubmitInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmSubmit(context, ref, purchaseInvoice),
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: const Text('Submit Purchase Invoice'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canCancelInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmCancel(context, ref, purchaseInvoice),
                          icon: const Icon(Icons.undo_rounded),
                          label: const Text('Cancel Purchase Invoice'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canPayInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _openPaymentSheet(context, ref, purchaseInvoice),
                          icon: const Icon(Icons.payments_outlined),
                          label: const Text('Payment'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canAmendInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(
                            '/purchase-invoices/new',
                            extra: purchaseInvoice.id,
                          ),
                          icon: const Icon(Icons.copy_all_outlined),
                          label: const Text('Amend Purchase Invoice'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canCreateReturnInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(
                            '/purchase-invoices/new',
                            extra: <String, String>{
                              'returnAgainstInvoiceId': purchaseInvoice.id,
                            },
                          ),
                          icon: const Icon(Icons.assignment_return_rounded),
                          label: const Text('Create Return Purchase Invoice'),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canDeleteInvoice)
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
    if (!purchaseInvoice.canDeleteDirectly) {
      context.showAppError(
        'Submitted purchase invoices must be cancelled before deletion.',
      );
      return;
    }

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

  Future<void> _confirmSubmit(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    if (!purchaseInvoice.isDraft) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Submit Purchase Invoice'),
          content: Text('Submit ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Submit'),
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
        .submitPurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      ref.invalidate(purchaseInvoiceDetailProvider(purchaseInvoice.id));
      context.showAppSuccess('Purchase invoice submitted.');
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    if (!purchaseInvoice.isSubmitted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancel Purchase Invoice'),
          content: Text('Cancel ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: const Text('Keep Submitted'),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: const Text('Cancel Invoice'),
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
        .cancelPurchaseInvoice(purchaseInvoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      ref.invalidate(purchaseInvoiceDetailProvider(purchaseInvoice.id));
      context.showAppSuccess(
        'Purchase invoice cancelled. You can amend or delete it now.',
      );
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _openPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final bool? paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PurchaseInvoicePaymentSheet(
        purchaseInvoice: purchaseInvoice,
      ),
    );
    if (paid == true) {
      ref.invalidate(purchaseInvoiceDetailProvider(purchaseInvoice.id));
    }
  }

  static String _formatDate(DateTime? value) {
    return AppDateFormat.formatDisplayDate(value, fallback: '-');
  }

  static String _formatDateTime(DateTime? value) {
    return AppDateFormat.formatDisplayDateTime(value, fallback: '-');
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

class _PurchaseInvoiceStatusField extends StatelessWidget {
  const _PurchaseInvoiceStatusField({
    required this.label,
    required this.status,
  });

  final String label;
  final String status;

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
        _PurchaseInvoiceStatusChip(status: status),
      ],
    );
  }
}

class _PurchaseInvoiceStatusChip extends StatelessWidget {
  const _PurchaseInvoiceStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, status);
    final String label = status.trim().isEmpty ? 'Draft' : status.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: tone.foreground,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  _StatusTone _resolveStatusTone(ThemeData theme, String status) {
    final String normalized = status.trim().toLowerCase();
    if (normalized.contains('paid') || normalized.contains('submit')) {
      return const _StatusTone(
        background: Color(0xFFDFF6E8),
        foreground: Color(0xFF136C3E),
      );
    }
    if (normalized.contains('cancel') || normalized.contains('overdue')) {
      return const _StatusTone(
        background: Color(0xFFFBE4E2),
        foreground: Color(0xFFB03A2E),
      );
    }
    if (normalized.contains('unpaid') || normalized.contains('pending')) {
      return const _StatusTone(
        background: Color(0xFFFFF0D9),
        foreground: Color(0xFF9A5A00),
      );
    }
    return _StatusTone(
      background: theme.colorScheme.secondaryContainer,
      foreground: theme.colorScheme.onSecondaryContainer,
    );
  }
}

class _StatusTone {
  const _StatusTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}
