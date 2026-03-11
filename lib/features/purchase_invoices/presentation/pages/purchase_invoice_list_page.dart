import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/purchase_invoice_entity.dart';
import '../controllers/purchase_invoices_controller.dart';
import '../state/purchase_invoices_state.dart';

class PurchaseInvoiceListPage extends ConsumerStatefulWidget {
  const PurchaseInvoiceListPage({super.key});

  @override
  ConsumerState<PurchaseInvoiceListPage> createState() =>
      _PurchaseInvoiceListPageState();
}

class _PurchaseInvoiceListPageState
    extends ConsumerState<PurchaseInvoiceListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(purchaseInvoicesControllerProvider.notifier)
          .loadPurchaseInvoices();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PurchaseInvoicesState state = ref.watch(
      purchaseInvoicesControllerProvider,
    );
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.purchaseInvoices,
      PermissionAction.read,
    );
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

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu_rounded),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Purchase Invoice',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/purchase-invoices/new'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add'),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: controller.onSearchChanged,
            hintText: 'Search by invoice, supplier, company, or status...',
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
            canWrite: canWrite,
            canDelete: canDelete,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    PurchaseInvoicesState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final PurchaseInvoicesController controller = ref.read(
      purchaseInvoicesControllerProvider.notifier,
    );

    if (state.status == PurchaseInvoicesStatus.loading &&
        state.purchaseInvoices.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == PurchaseInvoicesStatus.error &&
        state.purchaseInvoices.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load purchase invoices',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load purchase invoices'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadPurchaseInvoices,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.purchaseInvoices.isEmpty) {
      final String message = state.hasActiveFilters
          ? 'No purchase invoices match the current search.'
          : 'No purchase invoices found. Tap Add to create your first purchase invoice.';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadPurchaseInvoices,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              children: <Widget>[
                const _PurchaseInvoiceTableHeader(),
                ...List<Widget>.generate(state.purchaseInvoices.length, (
                  int index,
                ) {
                  final PurchaseInvoiceEntity invoice =
                      state.purchaseInvoices[index];
                  return Column(
                    children: <Widget>[
                      _PurchaseInvoiceListRow(
                        purchaseInvoice: invoice,
                        canRead: canRead,
                        canWrite: canWrite && invoice.isDraft,
                        canDelete: canDelete && invoice.isDraft,
                        onTap: canRead
                            ? () => context.push(
                                '/purchase-invoices/${Uri.encodeComponent(invoice.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          invoice,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.purchaseInvoices.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Theme.of(
                            context,
                          ).colorScheme.outlineVariant.withValues(alpha: 0.75),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    PurchaseInvoiceEntity purchaseInvoice, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push(
            '/purchase-invoices/${Uri.encodeComponent(purchaseInvoice.id)}',
          );
        }
        return;
      case 'edit':
        if (canWrite && purchaseInvoice.isDraft) {
          context.push(
            '/purchase-invoices/${Uri.encodeComponent(purchaseInvoice.id)}/edit',
          );
        }
        return;
      case 'delete':
        if (canDelete && purchaseInvoice.isDraft) {
          await _confirmDelete(context, purchaseInvoice);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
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
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _PurchaseInvoiceTableHeader extends StatelessWidget {
  const _PurchaseInvoiceTableHeader();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle headerStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w800,
      color: theme.colorScheme.onSecondaryContainer,
      letterSpacing: 0.2,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(flex: 3, child: Text('Invoice', style: headerStyle)),
          Expanded(flex: 3, child: Text('Supplier', style: headerStyle)),
          Expanded(flex: 2, child: Text('Amount', style: headerStyle)),
          Expanded(flex: 2, child: Text('Status', style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _PurchaseInvoiceListRow extends StatelessWidget {
  const _PurchaseInvoiceListRow({
    required this.purchaseInvoice,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final PurchaseInvoiceEntity purchaseInvoice;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final VoidCallback? onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accentColor = _statusColor(theme, purchaseInvoice.status);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 3,
              child: _ColumnText(
                title: purchaseInvoice.id,
                subtitle: _formatDate(purchaseInvoice.postingDate),
              ),
            ),
            Expanded(
              flex: 3,
              child: _ColumnText(
                title: purchaseInvoice.supplier,
                subtitle: purchaseInvoice.company,
              ),
            ),
            Expanded(
              flex: 2,
              child: _ColumnText(
                title:
                    '${purchaseInvoice.currency.isEmpty ? '' : '${purchaseInvoice.currency} '}${NumberDisplay.amount(purchaseInvoice.grandTotal)}',
                subtitle: purchaseInvoice.warehouse.isEmpty
                    ? '-'
                    : purchaseInvoice.warehouse,
                titleStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.topLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    purchaseInvoice.status.isEmpty
                        ? 'Draft'
                        : purchaseInvoice.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 32,
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                itemBuilder: (BuildContext context) {
                  return <PopupMenuEntry<String>>[
                    if (canRead)
                      const PopupMenuItem<String>(
                        value: 'view',
                        child: Text('View'),
                      ),
                    if (canWrite)
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                    if (canDelete)
                      const PopupMenuItem<String>(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
                  ];
                },
                onSelected: onAction,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime? value) {
    if (value == null) {
      return '-';
    }
    final DateTime local = value.toLocal();
    final String month = local.month.toString().padLeft(2, '0');
    final String day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  static Color _statusColor(ThemeData theme, String status) {
    switch (status.trim().toLowerCase()) {
      case 'submitted':
      case 'paid':
        return Colors.green.shade700;
      case 'cancelled':
      case 'canceled':
        return Colors.red.shade700;
      default:
        return theme.colorScheme.primary;
    }
  }
}

class _ColumnText extends StatelessWidget {
  const _ColumnText({
    required this.title,
    required this.subtitle,
    this.titleStyle,
  });

  final String title;
  final String subtitle;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title.trim().isEmpty ? '-' : title.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                titleStyle ??
                theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle.trim().isEmpty ? '-' : subtitle.trim(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
