import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/sales_invoice_entity.dart';
import '../controllers/sales_invoices_controller.dart';
import '../state/sales_invoices_state.dart';

class SalesInvoiceListPage extends ConsumerStatefulWidget {
  const SalesInvoiceListPage({super.key});

  @override
  ConsumerState<SalesInvoiceListPage> createState() =>
      _SalesInvoiceListPageState();
}

class _SalesInvoiceListPageState extends ConsumerState<SalesInvoiceListPage> {
  static const int _pageSize = 10;
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(salesInvoicesControllerProvider.notifier).loadSalesInvoices();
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
    if (_isLoadingMore) {
      return;
    }
    final int totalCount = ref.read(salesInvoicesControllerProvider).salesInvoices.length;
    if (_visibleCount >= totalCount) {
      return;
    }
    _isLoadingMore = true;
    try {
      setState(() {
        _visibleCount += _pageSize;
      });
    } finally {
      _isLoadingMore = false;
    }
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
                  onPressed: () => context.push('/sales-invoices/new'),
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
              setState(() {
                _visibleCount = _pageSize;
              });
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

    final List<SalesInvoiceEntity> pageItems = state.salesInvoices
        .take(_visibleCount)
        .toList(growable: false);

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _visibleCount = _pageSize;
        });
        await controller.loadSalesInvoices();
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
                        canAmend:
                            canCreate && canAmend && invoice.isCancelled,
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
                          canAmend:
                              canCreate && canAmend && invoice.isCancelled,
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
    required bool canAmend,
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
          context.push('/sales-invoices/new', extra: invoice.id);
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
    required this.canAmend,
    required this.onAction,
    this.onTap,
  });

  final SalesInvoiceEntity invoice;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final bool canSubmit;
  final bool canCancel;
  final bool canAmend;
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
                canAmend: canAmend,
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
    required this.canAmend,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final bool canSubmit;
  final bool canCancel;
  final bool canAmend;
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
