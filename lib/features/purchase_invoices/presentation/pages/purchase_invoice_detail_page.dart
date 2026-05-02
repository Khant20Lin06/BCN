import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';
import '../widgets/purchase_invoice_payment_sheet.dart';

class PurchaseInvoiceDetailPage extends ConsumerWidget {
  const PurchaseInvoiceDetailPage({super.key, required this.purchaseInvoiceId});

  final String purchaseInvoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
                  child: Text(l10n.retryLabel),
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
                  Expanded(
                    child: Text(
                      l10n.purchaseInvoiceDetailTitle,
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
                      label: Text(l10n.editLabel),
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
                      label: l10n.supplierLabel,
                      value: purchaseInvoice.supplier,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.companyLabel,
                      value: purchaseInvoice.company,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.postingDateLabel,
                      value: _formatDate(purchaseInvoice.postingDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.dueDateLabel,
                      value: _formatDate(purchaseInvoice.dueDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.currencyLabel,
                      value: purchaseInvoice.currency,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.warehouseLabel,
                      value: purchaseInvoice.warehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.isPaidLabel,
                      value: purchaseInvoice.isPaid ? l10n.yesLabel : l10n.noLabel,
                    ),
                    if (purchaseInvoice.isReturn ||
                        purchaseInvoice.returnAgainst.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.isReturnDebitNoteLabel,
                        value: purchaseInvoice.isReturn
                            ? l10n.yesLabel
                            : l10n.noLabel,
                      ),
                    ],
                    if (purchaseInvoice.returnAgainst.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.returnAgainstLabel,
                        value: purchaseInvoice.returnAgainst,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.paymentMode.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.modeOfPaymentLabel,
                        value: purchaseInvoice.paymentMode,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.cashBankAccount.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.cashBankAccountLabel,
                        value: purchaseInvoice.cashBankAccount,
                      ),
                    ],
                    if (purchaseInvoice.isPaid ||
                        purchaseInvoice.paymentAmount != null) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.paymentAmountLabel,
                        value:
                            '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.paymentAmount ?? purchaseInvoice.grandTotal)}',
                      ),
                    ],
                    const SizedBox(height: 14),
                    _PurchaseInvoiceStatusField(
                      label: l10n.statusLabel,
                      status: purchaseInvoice.statusLabel,
                    ),
                    if (purchaseInvoice.amendedFrom.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.amendedFromLabel,
                        value: purchaseInvoice.amendedFrom,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.grandTotalLabel,
                      value:
                          '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                    ),
                    if (purchaseInvoice.resolvedOutstandingAmount > 0) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.outstandingAmountLabel,
                        value:
                            '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.resolvedOutstandingAmount)}',
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: _formatDateTime(purchaseInvoice.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: _formatDateTime(purchaseInvoice.modified),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.itemsLabel,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (purchaseInvoice.items.isEmpty)
                      Text(
                        l10n.noPurchaseInvoiceItemsFoundMessage,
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
                                    '${l10n.qtyLabel} ${NumberDisplay.decimal(line.qty)}',
                                  ),
                                  Text(
                                    '${l10n.rateLabel} ${NumberDisplay.amount(line.rate ?? 0)}',
                                  ),
                                  if (uom.isNotEmpty) Text('${l10n.uomLabel} $uom'),
                                  if (warehouse.isNotEmpty)
                                    Text('${l10n.warehouseLabel} $warehouse'),
                                  if (batchNo.isNotEmpty)
                                    Text('${l10n.batchNoLabel} $batchNo'),
                                  if (serialNo.isNotEmpty)
                                    Text('${l10n.serialNoLabel} $serialNo'),
                                  if (expiryDate.isNotEmpty)
                                    Text('${l10n.expiryDateLabel} $expiryDate'),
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
                          label: Text('${l10n.submitLabel} ${l10n.purchaseInvoiceLabel}'),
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
                          label: Text(l10n.cancelInvoiceLabel),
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
                          label: Text(l10n.paymentLabel),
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
                          label: Text('${l10n.amendLabel} ${l10n.purchaseInvoiceLabel}'),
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
                          label: Text(
                            '${l10n.createTitle(l10n.returnLabel)} ${l10n.purchaseInvoiceLabel}',
                          ),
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
                          label: Text(l10n.deleteTitle(l10n.purchaseInvoiceLabel)),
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!purchaseInvoice.canDeleteDirectly) {
      context.showAppError(
        l10n.submittedPurchaseInvoicesMustBeCancelledBeforeDeletionMessage,
      );
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteTitle(l10n.purchaseInvoiceLabel)),
          content: Text(l10n.deleteConfirmationMessage(purchaseInvoice.id)),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.deleteLabel),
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
      context.showAppSuccess(l10n.purchaseInvoiceDeletedMessage);
      context.pop();
      return;
    }

    context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!purchaseInvoice.isDraft) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${l10n.submitLabel} ${l10n.purchaseInvoiceLabel}'),
          content: Text('${l10n.submitLabel} ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.submitLabel),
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
      context.showAppSuccess(l10n.purchaseInvoiceSubmittedMessage);
    } else {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    PurchaseInvoiceEntity purchaseInvoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!purchaseInvoice.isSubmitted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.cancelInvoiceLabel),
          content: Text('${l10n.cancelInvoiceLabel} ${purchaseInvoice.id}?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => context.pop(false),
              child: Text(l10n.keepSubmittedLabel),
            ),
            FilledButton(
              onPressed: () => context.pop(true),
              child: Text(l10n.cancelInvoiceLabel),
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
      context.showAppSuccess(l10n.purchaseInvoiceCancelledMessage);
    } else {
      context.showAppFailure(l10n.localizedPurchaseInvoiceFailure(failure));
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
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, status);
    final String label = status.trim().isEmpty ? l10n.draftLabel : status.trim();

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
