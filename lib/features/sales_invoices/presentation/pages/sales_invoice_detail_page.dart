import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/sales_invoices_controller.dart';

class SalesInvoiceDetailPage extends ConsumerWidget {
  const SalesInvoiceDetailPage({super.key, required this.salesInvoiceId});

  final String salesInvoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final session = ref.watch(authControllerProvider).session;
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

    final AsyncValue<SalesInvoiceEntity> invoiceAsync = ref.watch(
      salesInvoiceDetailProvider(salesInvoiceId),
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
                    salesInvoiceDetailProvider(salesInvoiceId),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (SalesInvoiceEntity invoice) {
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
                      'Sales Invoice Detail',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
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
                    _SalesInvoiceOverviewCard(invoice: invoice),
                    if (invoice.items.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 18),
                      const _SectionLabel(
                        title: 'Items',
                        subtitle:
                            'Invoice lines shown with quantity and item price.',
                      ),
                      const SizedBox(height: 12),
                      ...invoice.items.map(
                        (SalesInvoiceLineEntity line) =>
                            _SalesInvoiceLineCard(line: line),
                      ),
                    ],
                    const SizedBox(height: 18),
                    const _SectionLabel(
                      title: 'Commercial Details',
                      subtitle:
                          'Core invoice information used for sales and settlement.',
                    ),
                    const SizedBox(height: 12),
                    _ReadOnlyField(label: 'Name', value: invoice.id),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: 'Customer', value: invoice.customer),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Posting Date',
                      value: _formatDate(invoice.postingDate),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(label: 'Currency', value: invoice.currency),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Price List',
                      value: invoice.priceList,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Source Warehouse',
                      value: invoice.sourceWarehouse,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Include POS Payment',
                      value: invoice.isPos ? 'Yes' : 'No',
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Mode of Payment',
                      value: invoice.paymentMode,
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Payment Amount',
                      value: invoice.paymentAmount == null
                          ? '-'
                          : NumberDisplay.amount(invoice.paymentAmount),
                    ),
                    const SizedBox(height: 18),
                    const _SectionLabel(
                      title: 'Audit Trail',
                      subtitle:
                          'Creation and last modified timestamps from ERPNext.',
                    ),
                    const SizedBox(height: 12),
                    _ReadOnlyField(
                      label: 'Creation',
                      value: _formatDateTime(invoice.creation),
                    ),
                    const SizedBox(height: 14),
                    _ReadOnlyField(
                      label: 'Modified',
                      value: _formatDateTime(invoice.modified),
                    ),
                    const SizedBox(height: 20),
                    if (canDelete && invoice.isDraft)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, invoice),
                          icon: const Icon(Icons.delete_forever_rounded),
                          label: const Text('Delete Sales Invoice'),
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
    if (!invoice.isDraft) {
      context.showAppError('Only draft sales invoices can be deleted.');
      return;
    }

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Sales Invoice'),
          content: Text('Delete ${invoice.id}?'),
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
        .read(salesInvoicesControllerProvider.notifier)
        .deleteSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Sales invoice deleted.');
    } else {
      context.showAppFailure(failure);
    }

    if (failure == null && context.mounted) {
      context.pop();
    }
  }

  String _formatDate(DateTime? value) {
    if (value == null) {
      return '-';
    }
    return DateFormat('yyyy-MM-dd').format(value.toLocal());
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) {
      return '-';
    }
    return DateFormat('yyyy-MM-dd HH:mm').format(value.toLocal());
  }
}

class _SalesInvoiceOverviewCard extends StatelessWidget {
  const _SalesInvoiceOverviewCard({required this.invoice});

  final SalesInvoiceEntity invoice;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      invoice.id,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      invoice.customer.trim().isEmpty
                          ? '-'
                          : invoice.customer.trim(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              _SalesInvoiceStatusChip(status: invoice.status),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryMetric(
                  label: 'Grand Total',
                  value: NumberDisplay.amount(invoice.grandTotal),
                  emphasize: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: 'Payment',
                  value: NumberDisplay.amount(invoice.paymentAmount),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryMetric(
                  label: 'Mode',
                  value: invoice.paymentMode.trim().isEmpty
                      ? (invoice.isPos ? 'POS' : '-')
                      : invoice.paymentMode.trim(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.32,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                (emphasize
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.titleSmall)
                    ?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: emphasize ? theme.colorScheme.primary : null,
                    ),
          ),
        ],
      ),
    );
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
                Text(
                  line.itemCode,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Qty ${NumberDisplay.decimal(line.qty)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
    );
  }
}

class _SalesInvoiceStatusChip extends StatelessWidget {
  const _SalesInvoiceStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _StatusTone tone = _resolveStatusTone(theme, status);
    final String label = status.trim().isEmpty ? 'Draft' : status.trim();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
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
