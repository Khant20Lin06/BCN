import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/print_action_coordinator.dart';
import '../controllers/sales_invoices_controller.dart';
import '../state/sales_invoices_state.dart';
import '../utils/sales_invoice_print_actions.dart';
import '../widgets/sales_invoice_payment_sheet.dart';

class SalesInvoiceListPage extends ConsumerStatefulWidget {
  const SalesInvoiceListPage({super.key});

  @override
  ConsumerState<SalesInvoiceListPage> createState() =>
      _SalesInvoiceListPageState();
}

class _SalesInvoiceListPageState extends ConsumerState<SalesInvoiceListPage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  bool _idlePrefetchScheduled = false;
  final Set<String> _preparedPrintInvoiceIds = <String>{};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(salesInvoicesControllerProvider.notifier).loadSalesInvoices();
      _scheduleIdleItemPrefetch();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Sales Invoice',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref
              .read(salesInvoicesControllerProvider.notifier)
              .loadSalesInvoices();
        },
      );
      unawaited(_liveRefreshBinding?.attach());
    });
  }

  void _scheduleIdleItemPrefetch() {
    if (_idlePrefetchScheduled) {
      return;
    }
    _idlePrefetchScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      if (!mounted) {
        return;
      }
      await ref
          .read(salesInvoicesControllerProvider.notifier)
          .prefetchItemOptions();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _liveRefreshBinding?.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final double threshold = _scrollController.position.maxScrollExtent - 160;
    if (_scrollController.position.pixels >= threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    await ref
        .read(salesInvoicesControllerProvider.notifier)
        .loadMoreSalesInvoices();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SalesInvoicesState state = ref.watch(salesInvoicesControllerProvider);
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.salesInvoices,
      PermissionAction.read,
    );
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
              Expanded(
                child: Text(
                  'Sales Invoice',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.go(AppNavigationConfig.posRoute),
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
            onChanged: (String value) {
              controller.onSearchChanged(value);
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
            canCreate: canCreate,
            canWrite: canWrite,
            canDelete: canDelete,
            canSubmit: canSubmitInvoice,
            canCancel: canCancelInvoice,
            canAmend: canAmendInvoice,
            canPrint: canPrintInvoice,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    SalesInvoicesState state, {
    required bool canRead,
    required bool canCreate,
    required bool canWrite,
    required bool canDelete,
    required bool canSubmit,
    required bool canCancel,
    required bool canAmend,
    required bool canPrint,
  }) {
    final SalesInvoicesController controller = ref.read(
      salesInvoicesControllerProvider.notifier,
    );

    if (state.status == SalesInvoicesStatus.loading &&
        state.salesInvoices.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == SalesInvoicesStatus.error &&
        state.salesInvoices.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load sales invoices',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load sales invoices'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadSalesInvoices,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.salesInvoices.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No sales invoices found. Tap Add to create your first invoice.',
          ),
        ),
      );
    }

    final List<SalesInvoiceEntity> pageItems = state.salesInvoices;
    _scheduleVisiblePrintPreparation(pageItems, canPrint: canPrint);

    return RefreshIndicator(
      onRefresh: () async {
        await controller.loadSalesInvoices();
        _scheduleIdleItemPrefetch();
      },
      child: ListView(
        controller: _scrollController,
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
                const _SalesInvoiceTableHeader(),
                ...List<Widget>.generate(pageItems.length, (
                  int index,
                ) {
                  final SalesInvoiceEntity invoice = pageItems[index];
                  return Column(
                    children: <Widget>[
                      _SalesInvoiceListRow(
                        invoice: invoice,
                        canRead: canRead,
                        canWrite: canWrite && invoice.isDraft,
                        canDelete: canDelete && invoice.canDeleteDirectly,
                        canSubmit: canSubmit && invoice.isDraft,
                        canCancel: canCancel && invoice.isSubmitted,
                        canReturn:
                            canCreate && invoice.canCreateReturn,
                        canAmend:
                            canCreate && canAmend && invoice.isCancelled,
                        canPay: canCreate && invoice.canPayNow,
                        canPrint: canPrint,
                        onPrintMenuOpened: canPrint
                            ? () => _prepareInvoiceForPrint(invoice)
                            : null,
                        onTap: canRead
                            ? () => context.push(
                                '/sales-invoices/${Uri.encodeComponent(invoice.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          invoice,
                          canRead: canRead,
                          canCreate: canCreate,
                          canWrite: canWrite && invoice.isDraft,
                          canDelete: canDelete && invoice.canDeleteDirectly,
                          canSubmit: canSubmit && invoice.isDraft,
                          canCancel: canCancel && invoice.isSubmitted,
                          canReturn:
                              canCreate && invoice.canCreateReturn,
                          canAmend:
                              canCreate && canAmend && invoice.isCancelled,
                          canPrint: canPrint,
                        ),
                      ),
                      if (index != pageItems.length - 1)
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
          if (state.isLoadingMore)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    SalesInvoiceEntity invoice, {
    required bool canRead,
    required bool canCreate,
    required bool canWrite,
    required bool canDelete,
    required bool canSubmit,
    required bool canCancel,
    required bool canReturn,
    required bool canAmend,
    required bool canPrint,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push('/sales-invoices/${Uri.encodeComponent(invoice.id)}');
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push(
            '/sales-invoices/${Uri.encodeComponent(invoice.id)}/edit',
          );
        }
        return;
      case 'submit':
        if (canSubmit) {
          await _confirmSubmit(context, invoice);
        }
        return;
      case 'cancel':
        if (canCancel) {
          await _confirmCancel(context, invoice);
        }
        return;
      case 'amend':
        if (canCreate && canAmend) {
          context.push(
            '/sales-invoices/new',
            extra: <String, String>{'amendedFromInvoiceId': invoice.id},
          );
        }
        return;
      case 'return':
        if (canCreate && canReturn) {
          context.push(
            AppNavigationConfig.posCartRoute,
            extra: <String, String>{'returnAgainstInvoiceId': invoice.id},
          );
        }
        return;
      case 'payment':
        if (canCreate && invoice.canPayNow) {
          await _openPaymentSheet(context, invoice);
        }
        return;
      case 'print':
        if (canPrint) {
          await _printInvoice(context, invoice);
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, invoice);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SalesInvoiceEntity invoice,
  ) async {
    if (!invoice.canDeleteDirectly) {
      context.showAppError(
        'Submitted sales invoices must be cancelled before deletion.',
      );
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
  }

  void _scheduleVisiblePrintPreparation(
    List<SalesInvoiceEntity> invoices, {
    required bool canPrint,
  }) {
    if (!canPrint || invoices.isEmpty) {
      return;
    }
    final List<SalesInvoiceEntity> candidates = invoices
        .where((SalesInvoiceEntity invoice) => invoice.id.trim().isNotEmpty)
        .where(
          (SalesInvoiceEntity invoice) =>
              !_preparedPrintInvoiceIds.contains(invoice.id),
        )
        .take(3)
        .toList(growable: false);
    if (candidates.isEmpty) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      for (final SalesInvoiceEntity invoice in candidates) {
        unawaited(_prepareInvoiceForPrint(invoice));
      }
    });
  }

  Future<void> _prepareInvoiceForPrint(SalesInvoiceEntity invoice) async {
    if (!mounted || invoice.id.trim().isEmpty) {
      return;
    }
    if (_preparedPrintInvoiceIds.contains(invoice.id)) {
      return;
    }
    _preparedPrintInvoiceIds.add(invoice.id);
    try {
      await ref
          .read(printActionCoordinatorProvider)
          .prepareSavedSetup(context, invoice: invoice);
    } catch (_) {
      _preparedPrintInvoiceIds.remove(invoice.id);
    }
  }

  Future<void> _openPaymentSheet(
    BuildContext context,
    SalesInvoiceEntity invoice,
  ) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) =>
          SalesInvoicePaymentSheet(salesInvoice: invoice),
    );
  }

  Future<void> _printInvoice(
    BuildContext context,
    SalesInvoiceEntity invoice,
  ) {
    return showSalesInvoicePrintActions(
      context,
      ref,
      invoice: invoice,
    );
  }

  Future<void> _confirmSubmit(
    BuildContext context,
    SalesInvoiceEntity invoice,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Submit Sales Invoice'),
          content: Text('Submit ${invoice.id}?'),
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
        .read(salesInvoicesControllerProvider.notifier)
        .submitSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Sales invoice submitted.');
    } else {
      context.showAppFailure(failure);
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    SalesInvoiceEntity invoice,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cancel Sales Invoice'),
          content: Text('Cancel ${invoice.id}?'),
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
        .read(salesInvoicesControllerProvider.notifier)
        .cancelSalesInvoice(invoice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess(
        'Sales invoice cancelled. You can amend or delete it now.',
      );
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _SalesInvoiceTableHeader extends StatelessWidget {
  const _SalesInvoiceTableHeader();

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
          Expanded(flex: 5, child: Text('Customer', style: headerStyle)),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text('Amount', style: headerStyle),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 88,
            child: Text('Status', style: headerStyle),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

class _SalesInvoiceListRow extends StatelessWidget {
  const _SalesInvoiceListRow({
    required this.invoice,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.canSubmit,
    required this.canCancel,
    required this.canReturn,
    required this.canAmend,
    required this.canPay,
    required this.canPrint,
    this.onPrintMenuOpened,
    required this.onAction,
    this.onTap,
  });

  final SalesInvoiceEntity invoice;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final bool canSubmit;
  final bool canCancel;
  final bool canReturn;
  final bool canAmend;
  final bool canPay;
  final bool canPrint;
  final VoidCallback? onPrintMenuOpened;
  final VoidCallback? onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle valueStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  invoice.customer.trim().isEmpty ? '-' : invoice.customer.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: valueStyle,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        NumberDisplay.amount(invoice.grandTotal),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        invoice.currency.trim().isEmpty
                            ? '-'
                            : invoice.currency.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 88,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _SalesInvoiceStatusChip(status: invoice.status),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 32,
              child: _SalesInvoiceActionButton(
                canRead: canRead,
                canWrite: canWrite,
                canDelete: canDelete,
                canSubmit: canSubmit,
                canCancel: canCancel,
                canReturn: canReturn,
                canAmend: canAmend,
                canPay: canPay,
                canPrint: canPrint,
                onPrintMenuOpened: onPrintMenuOpened,
                onAction: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SalesInvoiceActionButton extends StatelessWidget {
  const _SalesInvoiceActionButton({
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.canSubmit,
    required this.canCancel,
    required this.canReturn,
    required this.canAmend,
    required this.canPay,
    required this.canPrint,
    this.onPrintMenuOpened,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final bool canSubmit;
  final bool canCancel;
  final bool canReturn;
  final bool canAmend;
  final bool canPay;
  final bool canPrint;
  final VoidCallback? onPrintMenuOpened;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (canRead) {
      entries.add(
        const PopupMenuItem<String>(value: 'view', child: Text('View')),
      );
    }
    if (canWrite) {
      entries.add(
        const PopupMenuItem<String>(value: 'edit', child: Text('Edit')),
      );
    }
    if (canSubmit) {
      entries.add(
        const PopupMenuItem<String>(value: 'submit', child: Text('Submit')),
      );
    }
    if (canCancel) {
      entries.add(
        const PopupMenuItem<String>(value: 'cancel', child: Text('Cancel')),
      );
    }
    if (canReturn) {
      entries.add(
        const PopupMenuItem<String>(value: 'return', child: Text('Return')),
      );
    }
    if (canPay) {
      entries.add(
        const PopupMenuItem<String>(value: 'payment', child: Text('Payment')),
      );
    }
    if (canPrint) {
      entries.add(
        const PopupMenuItem<String>(value: 'print', child: Text('Print')),
      );
    }
    if (canAmend) {
      entries.add(
        const PopupMenuItem<String>(value: 'amend', child: Text('Amend')),
      );
    }
    if (canDelete) {
      entries.add(
        const PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
      );
    }

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      onOpened: onPrintMenuOpened,
      onSelected: onAction,
      itemBuilder: (BuildContext context) => entries,
      icon: Icon(
        Icons.more_vert_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    if (normalized.contains('return')) {
      return const _StatusTone(
        background: Color(0xFFE5EEFF),
        foreground: Color(0xFF244B9A),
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
