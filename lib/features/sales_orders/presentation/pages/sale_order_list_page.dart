import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/utils/number_display.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/sale_order_entity.dart';
import '../controllers/sale_orders_list_controller.dart';
import '../controllers/sales_orders_controller.dart';
import '../state/sale_orders_state.dart';

class SaleOrderListPage extends ConsumerStatefulWidget {
  const SaleOrderListPage({super.key});

  @override
  ConsumerState<SaleOrderListPage> createState() => _SaleOrderListPageState();
}

class _SaleOrderListPageState extends ConsumerState<SaleOrderListPage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(saleOrdersListControllerProvider.notifier).loadSaleOrders();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Sales Order',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref
              .read(saleOrdersListControllerProvider.notifier)
              .loadSaleOrders();
        },
      );
      unawaited(_liveRefreshBinding?.attach());
    });
  }

  @override
  void dispose() {
    _liveRefreshBinding?.dispose();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final double threshold = _scrollController.position.maxScrollExtent - 160;
    if (_scrollController.position.pixels >= threshold) {
      unawaited(
        ref.read(saleOrdersListControllerProvider.notifier).loadMoreSaleOrders(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final SaleOrdersState state = ref.watch(saleOrdersListControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final bool canCreate = AppPermissionResolver.canOpenPos(session);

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
                  l10n.saleOrderTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () =>
                      context.push(AppNavigationConfig.saleOrdersCreateRoute),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addLabel),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SearchField(
            controller: _searchController,
            onChanged: (String value) {
              ref
                  .read(saleOrdersListControllerProvider.notifier)
                  .onSearchChanged(value);
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(child: _buildBody(context, state)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, SaleOrdersState state) {
    final SaleOrdersListController listController = ref.read(
      saleOrdersListControllerProvider.notifier,
    );

    if (state.status == SaleOrdersStatus.loading && state.saleOrders.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == SaleOrdersStatus.error && state.saleOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                state.errorMessage ??
                    AppLocalizations.of(context)!.saleOrdersFailedToLoadMessage,
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: listController.loadSaleOrders,
                child: Text(AppLocalizations.of(context)!.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    if (state.saleOrders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            AppLocalizations.of(context)!.saleOrdersEmptyMessage,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: listController.loadSaleOrders,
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
                const _SaleOrderTableHeader(),
                ...List<Widget>.generate(state.saleOrders.length, (int index) {
                  final SaleOrderEntity order = state.saleOrders[index];
                  return Column(
                    children: <Widget>[
                      _SaleOrderListRow(
                        order: order,
                        onAction: (String action) =>
                            _onAction(context, action, order),
                      ),
                      if (index != state.saleOrders.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Theme.of(context).colorScheme.outlineVariant
                              .withValues(alpha: 0.55),
                        ),
                    ],
                  );
                }),
                if (state.isLoadingMore)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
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
    SaleOrderEntity order,
  ) async {
    switch (action) {
      case 'submit':
        await _submitOrder(context, order);
      case 'cancel':
        await _cancelOrder(context, order);
      case 'delete':
        await _deleteOrder(context, order);
    }
  }

  Future<void> _submitOrder(BuildContext context, SaleOrderEntity order) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.saleOrderSubmitTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.saleOrderSubmitConfirmationMessage(order.id),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.noLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.yesLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final Failure? failure = await ref
        .read(salesOrdersControllerProvider)
        .submitSalesOrder(order.id);
    if (!context.mounted) {
      return;
    }
    if (failure == null) {
      context.showAppSuccess(
        AppLocalizations.of(context)!.saleOrderSubmittedSuccessfullyMessage(
          order.id,
        ),
      );
      await ref.read(saleOrdersListControllerProvider.notifier).loadSaleOrders();
      return;
    }
    context.showAppFailure(failure);
  }

  Future<void> _cancelOrder(BuildContext context, SaleOrderEntity order) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.saleOrderCancelTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.saleOrderCancelConfirmationMessage(order.id),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.noLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.yesLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final Failure? failure = await ref
        .read(salesOrdersControllerProvider)
        .cancelSalesOrder(order.id);
    if (!context.mounted) {
      return;
    }
    if (failure == null) {
      context.showAppSuccess(
        AppLocalizations.of(context)!.saleOrderCancelledSuccessfullyMessage(
          order.id,
        ),
      );
      await ref.read(saleOrdersListControllerProvider.notifier).loadSaleOrders();
      return;
    }
    context.showAppFailure(failure);
  }

  Future<void> _deleteOrder(BuildContext context, SaleOrderEntity order) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.saleOrderDeleteTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.saleOrderDeleteConfirmationMessage(order.id),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.noLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.yesLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final Failure? failure = await ref
        .read(salesOrdersControllerProvider)
        .deleteSalesOrder(order.id);
    if (!context.mounted) {
      return;
    }
    if (failure == null) {
      context.showAppSuccess(
        AppLocalizations.of(context)!.saleOrderDeletedSuccessfullyMessage(
          order.id,
        ),
      );
      await ref.read(saleOrdersListControllerProvider.notifier).loadSaleOrders();
      return;
    }
    context.showAppFailure(failure);
  }
}

class _SaleOrderTableHeader extends StatelessWidget {
  const _SaleOrderTableHeader();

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
          Expanded(
            flex: 5,
            child: Text(
              AppLocalizations.of(context)!.customerLabel,
              style: headerStyle,
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                AppLocalizations.of(context)!.amountLabel,
                style: headerStyle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 88,
            child: Text(
              AppLocalizations.of(context)!.statusLabel,
              style: headerStyle,
            ),
          ),
          const SizedBox(width: 36),
        ],
      ),
    );
  }
}

class _SaleOrderListRow extends StatelessWidget {
  const _SaleOrderListRow({required this.order, required this.onAction});

  final SaleOrderEntity order;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle valueStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                order.resolvedCustomerLabel,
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
                      NumberDisplay.amount(order.grandTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      order.currency.trim().isEmpty ? '-' : order.currency.trim(),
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
              child: _SaleOrderStatusChip(status: order.status),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 32,
            child: _SaleOrderActionButton(order: order, onAction: onAction),
          ),
        ],
      ),
    );
  }
}

class _SaleOrderActionButton extends StatelessWidget {
  const _SaleOrderActionButton({required this.order, required this.onAction});

  final SaleOrderEntity order;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (order.isDraft) {
      entries.add(
        PopupMenuItem<String>(
          value: 'submit',
          child: Text(AppLocalizations.of(context)!.submitLabel),
        ),
      );
    }
    if (order.isSubmitted) {
      entries.add(
        PopupMenuItem<String>(
          value: 'cancel',
          child: Text(AppLocalizations.of(context)!.cancelLabel),
        ),
      );
    }
    if (order.canDeleteDirectly) {
      entries.add(
        PopupMenuItem<String>(
          value: 'delete',
          child: Text(AppLocalizations.of(context)!.deleteLabel),
        ),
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

class _SaleOrderStatusChip extends StatelessWidget {
  const _SaleOrderStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final _SaleOrderStatusTone tone = _resolveStatusTone(theme, status);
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

  _SaleOrderStatusTone _resolveStatusTone(ThemeData theme, String status) {
    final String normalized = status.trim().toLowerCase();
    if (normalized.contains('submit') || normalized.contains('confirm')) {
      return const _SaleOrderStatusTone(
        background: Color(0xFFDFF6E8),
        foreground: Color(0xFF136C3E),
      );
    }
    if (normalized.contains('cancel')) {
      return const _SaleOrderStatusTone(
        background: Color(0xFFFBE4E2),
        foreground: Color(0xFFB03A2E),
      );
    }
    if (normalized.contains('draft') || normalized.contains('open')) {
      return const _SaleOrderStatusTone(
        background: Color(0xFFFFF0D9),
        foreground: Color(0xFF9A5A00),
      );
    }
    return _SaleOrderStatusTone(
      background: theme.colorScheme.secondaryContainer,
      foreground: theme.colorScheme.onSecondaryContainer,
    );
  }
}

class _SaleOrderStatusTone {
  const _SaleOrderStatusTone({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;
}
