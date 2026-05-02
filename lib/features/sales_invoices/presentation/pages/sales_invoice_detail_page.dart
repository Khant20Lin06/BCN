import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/app_date_format.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../l10n/app_localizations_x.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/print_action_coordinator.dart';
import '../controllers/sales_invoices_controller.dart';
import '../utils/sales_invoice_print_actions.dart';
import '../widgets/sales_invoice_payment_sheet.dart';

class SalesInvoiceDetailPage extends ConsumerStatefulWidget {
  const SalesInvoiceDetailPage({super.key, required this.salesInvoiceId});

  final String salesInvoiceId;

  @override
  ConsumerState<SalesInvoiceDetailPage> createState() =>
      _SalesInvoiceDetailPageState();
}

class _SalesInvoiceDetailPageState
    extends ConsumerState<SalesInvoiceDetailPage> {
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  String? _preparedPrintInvoiceId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveRefreshBinding();
    });
  }

  @override
  void didUpdateWidget(covariant SalesInvoiceDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.salesInvoiceId == widget.salesInvoiceId) {
      return;
    }
    _preparedPrintInvoiceId = null;
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveRefreshBinding();
    });
  }

  @override
  void dispose() {
    _liveRefreshBinding?.dispose();
    super.dispose();
  }

  Future<void> _attachLiveRefreshBinding() async {
    if (!mounted) {
      return;
    }
    _liveRefreshBinding?.dispose();
    _liveRefreshBinding = DoctypeLiveRefreshBinding(
      ref: ref,
      session: ref.read(authControllerProvider).session,
      doctype: 'Sales Invoice',
      onRefresh: _handleLiveRefresh,
    );
    await _liveRefreshBinding?.attach();
  }

  Future<void> _handleLiveRefresh() async {
    if (!mounted) {
      return;
    }
    ref.invalidate(salesInvoiceDetailProvider(widget.salesInvoiceId));
    await ref.read(salesInvoicesControllerProvider.notifier).loadSalesInvoices();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.delete,
    );
    final bool canSubmitInvoice = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.submit,
    );
    final bool canCancelInvoice = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.cancel,
    );
    final bool canAmendInvoice = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.amend,
    );
    final bool canPrintInvoice = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.print,
    );
    final bool canCreateReturn = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.create,
    );

    final AsyncValue<SalesInvoiceEntity> invoiceAsync = ref.watch(
      salesInvoiceDetailProvider(widget.salesInvoiceId),
    );

    return invoiceAsync.when(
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
                    salesInvoiceDetailProvider(widget.salesInvoiceId),
                  ),
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (SalesInvoiceEntity invoice) {
        final bool canPayInvoice = canCreate && invoice.canPayNow;
        _schedulePrintPreparation(invoice, canPrintInvoice: canPrintInvoice);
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
                      l10n.salesInvoiceDetailTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (canPrintInvoice)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton.icon(
                        onPressed: () => showSalesInvoicePrintActions(
                          context,
                          ref,
                          invoice: invoice,
                        ),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(l10n.printLabel),
                      ),
                    ),
                  if (canWrite && invoice.isDraft)
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        final bool? changed = await context.push<bool>(
                          '/sales-invoices/${Uri.encodeComponent(invoice.id)}/edit',
                        );
                        if (changed == true) {
                          ref.invalidate(
                            salesInvoiceDetailProvider(invoice.id),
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
                    if (invoice.items.isNotEmpty) ...<Widget>[
                      _SectionLabel(
                        title: l10n.itemsLabel,
                        subtitle: l10n.salesInvoiceItemsSectionSubtitle,
                      ),
                      const SizedBox(height: 12),
                      ...invoice.items.map(
                        (SalesInvoiceLineEntity line) =>
                            _SalesInvoiceLineCard(line: line),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _SectionLabel(
                      title: l10n.commercialDetailsLabel,
                      subtitle: l10n.salesInvoiceCommercialDetailsSubtitle,
                    ),
                    const SizedBox(height: 12),
                    _ReadOnlyField(label: l10n.nameLabel, value: invoice.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: l10n.customerLabel, value: invoice.customer),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.postingDateLabel,
                      value: _formatDate(invoice.postingDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.dueDateLabel,
                      value: _formatDate(invoice.dueDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: l10n.currencyLabel, value: invoice.currency),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.priceListLabel,
                      value: invoice.priceList,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.sourceWarehouseLabel,
                      value: invoice.sourceWarehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.includePosPaymentLabel,
                      value: invoice.isPos ? l10n.yesLabel : l10n.noLabel,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modeOfPaymentLabel,
                      value: invoice.paymentMode,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.cashBankAccountLabel,
                      value: invoice.cashBankAccount,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.returnCreditNoteLabel,
                      value: invoice.isReturn ? l10n.yesLabel : l10n.noLabel,
                    ),
                    if (invoice.returnAgainst.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.returnAgainstLabel,
                        value: invoice.returnAgainst,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.paymentAmountLabel,
                      value: invoice.paymentAmount == null
                          ? '-'
                          : NumberDisplay.amount(invoice.paymentAmount),
                    ),
                    if (invoice.resolvedOutstandingAmount > 0) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.outstandingAmountLabel,
                        value:
                            '${invoice.currency.trim().isEmpty ? '' : '${invoice.currency} '}${NumberDisplay.amount(invoice.resolvedOutstandingAmount)}',
                      ),
                    ],
                    if (invoice.amendedFrom.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      _ReadOnlyField(
                        label: l10n.amendedFromLabel,
                        value: invoice.amendedFrom,
                      ),
                    ],
                    const SizedBox(height: 18),
                    _SectionLabel(
                      title: l10n.auditTrailLabel,
                      subtitle: l10n.salesInvoiceAuditTrailSubtitle,
                    ),
                    const SizedBox(height: 12),
                    _ReadOnlyField(
                      label: l10n.creationLabel,
                      value: _formatDateTime(invoice.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: l10n.modifiedLabel,
                      value: _formatDateTime(invoice.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canPrintInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => showSalesInvoicePrintActions(
                            context,
                            ref,
                          invoice: invoice,
                        ),
                        icon: const Icon(Icons.print_outlined),
                          label: Text(l10n.salesInvoicePrintActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (invoice.isDraft && canSubmitInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmSubmit(context, ref, invoice),
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(l10n.salesInvoiceSubmitActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (invoice.isSubmitted && canCancelInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _confirmCancel(context, ref, invoice),
                          icon: const Icon(Icons.undo_rounded),
                          label: Text(l10n.salesInvoiceCancelActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canPayInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              _openPaymentSheet(context, ref, invoice),
                          icon: const Icon(Icons.payments_outlined),
                          label: Text(l10n.paymentLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (invoice.isSubmitted &&
                        invoice.canCreateReturn &&
                        canCreateReturn) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(
                            AppNavigationConfig.posCartRoute,
                            extra: <String, String>{
                              'returnAgainstInvoiceId': invoice.id,
                            },
                          ),
                          icon: const Icon(Icons.assignment_return_rounded),
                          label: Text(l10n.salesInvoiceCreateReturnActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (invoice.isCancelled &&
                        canCreate &&
                        canAmendInvoice) ...<Widget>[
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => context.push(
                            '/sales-invoices/new',
                            extra: <String, String>{
                              'amendedFromInvoiceId': invoice.id,
                            },
                          ),
                          icon: const Icon(Icons.copy_all_outlined),
                          label: Text(l10n.salesInvoiceAmendActionLabel),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (canDelete && invoice.canDeleteDirectly)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, invoice),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: Text(l10n.salesInvoiceDeleteActionLabel),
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
    SalesInvoiceEntity invoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!invoice.canDeleteDirectly) {
      context.showAppError(l10n.salesInvoiceDeleteRequiresCancelMessage);
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.salesInvoiceDeleteActionLabel),
          content: Text(l10n.salesInvoiceDeleteConfirmationMessage(invoice.id)),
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
        .read(salesInvoicesControllerProvider.notifier)
        .deleteSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(l10n.salesInvoiceDeletedSuccessfullyMessage);
    } else {
      context.showAppFailure(l10n.localizedSalesInvoiceFailure(failure));
    }

    if (failure == null && context.mounted) {
      context.pop();
    }
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    WidgetRef ref,
    SalesInvoiceEntity invoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!invoice.isDraft) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.salesInvoiceSubmitActionLabel),
          content: Text(l10n.salesInvoiceSubmitConfirmationMessage(invoice.id)),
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
        .read(salesInvoicesControllerProvider.notifier)
        .submitSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      ref.invalidate(salesInvoiceDetailProvider(invoice.id));
      context.showAppSuccess(l10n.salesInvoiceSubmittedSuccessfullyMessage);
    } else {
      context.showAppFailure(l10n.localizedSalesInvoiceFailure(failure));
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    SalesInvoiceEntity invoice,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!invoice.isSubmitted) {
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.salesInvoiceCancelActionLabel),
          content: Text(l10n.salesInvoiceCancelConfirmationMessage(invoice.id)),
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
        .read(salesInvoicesControllerProvider.notifier)
        .cancelSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      ref.invalidate(salesInvoiceDetailProvider(invoice.id));
      context.showAppSuccess(l10n.salesInvoiceCancelledSuccessfullyMessage);
    } else {
      context.showAppFailure(l10n.localizedSalesInvoiceFailure(failure));
    }
  }

  Future<void> _openPaymentSheet(
    BuildContext context,
    WidgetRef ref,
    SalesInvoiceEntity invoice,
  ) async {
    final bool? paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) =>
          SalesInvoicePaymentSheet(salesInvoice: invoice),
    );
    if (paid == true) {
      ref.invalidate(salesInvoiceDetailProvider(invoice.id));
    }
  }

  void _schedulePrintPreparation(
    SalesInvoiceEntity invoice, {
    required bool canPrintInvoice,
  }) {
    if (!canPrintInvoice || _preparedPrintInvoiceId == invoice.id) {
      return;
    }
    _preparedPrintInvoiceId = invoice.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(
        ref
            .read(printActionCoordinatorProvider)
            .prepareSavedSetup(context, invoice: invoice),
      );
    });
  }

  String _formatDate(DateTime? value) {
    return AppDateFormat.formatDisplayDate(value, fallback: '-');
  }

  String _formatDateTime(DateTime? value) {
    return AppDateFormat.formatDisplayDateTime(value, fallback: '-');
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SalesInvoiceLineCard extends StatelessWidget {
  const _SalesInvoiceLineCard({required this.line});

  final SalesInvoiceLineEntity line;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String batchNo = line.batchNo.trim();
    final String serialNo = line.serialNo.trim();
    final String expiryDate = line.expiryDate == null
        ? ''
        : AppDateFormat.formatDisplayDate(line.expiryDate);
    final String uom = line.uom.trim();
    final bool hasTrackingDetails =
        batchNo.isNotEmpty ||
        serialNo.isNotEmpty ||
        expiryDate.isNotEmpty ||
        uom.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            line.itemCode,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${l10n.qtyLabel} ${NumberDisplay.decimal(line.qty)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer.withValues(
                          alpha: 0.7,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        NumberDisplay.amount(line.rate),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (hasTrackingDetails) ...<Widget>[
                  const SizedBox(height: 10),
                  if (uom.isNotEmpty)
                    Text(
                      '${l10n.uomLabel} $uom',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (batchNo.isNotEmpty)
                    Text(
                      '${l10n.batchLabel} $batchNo',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (serialNo.isNotEmpty)
                    Text(
                      '${l10n.serialLabel} $serialNo',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (expiryDate.isNotEmpty)
                    Text(
                      '${l10n.expiryDateLabel} $expiryDate',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String normalizedValue = value.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 0.3,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.primary,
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
          child: Text(normalizedValue.isEmpty ? '-' : normalizedValue),
        ),
      ],
    );
  }
}
