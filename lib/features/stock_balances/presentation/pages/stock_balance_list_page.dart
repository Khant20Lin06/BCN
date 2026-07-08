import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../../reports/presentation/widgets/report_empty_state.dart';
import '../../domain/entities/stock_balance_entity.dart';
import '../controllers/stock_balances_controller.dart';
import '../state/stock_balances_state.dart';

class StockBalanceListPage extends ConsumerStatefulWidget {
  const StockBalanceListPage({super.key});

  @override
  ConsumerState<StockBalanceListPage> createState() =>
      _StockBalanceListPageState();
}

class _StockBalanceListPageState extends ConsumerState<StockBalanceListPage> {
  static final NumberFormat _quantityFormat = NumberFormat('#,##0.##');

  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  DoctypeLiveRefreshBinding? _liveRefreshBinding;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(stockBalancesControllerProvider.notifier).loadStockBalances();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Bin',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref
              .read(stockBalancesControllerProvider.notifier)
              .loadStockBalances(resetSearch: false);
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
      ref
          .read(stockBalancesControllerProvider.notifier)
          .loadMoreStockBalances();
    }
  }

  Future<void> _refreshWithCurrentSearch() => ref
      .read(stockBalancesControllerProvider.notifier)
      .loadStockBalances(resetSearch: false);

  Future<void> _scanBarcodeOrQr() async {
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }

    final String normalized = code.trim();
    final StockBalancesController controller = ref.read(
      stockBalancesControllerProvider.notifier,
    );
    final StockBalanceEntity? matched = await controller
        .findFirstStockBalanceForBarcodeOrItem(normalized);
    if (!mounted) {
      return;
    }

    if (matched == null) {
      _searchController.text = normalized;
      controller.onSearchChanged(normalized);
      context.showAppError(
        AppLocalizations.of(context)!.noStockItemFoundForBarcodeMessage(
          normalized,
        ),
      );
      return;
    }

    _searchController.text = matched.itemCode;
    controller.onSearchChanged(matched.itemCode);

    final session = ref.read(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.stockBalances,
      PermissionAction.read,
    );
    if (!canRead) {
      return;
    }

    context.push('/stock-balances/${Uri.encodeComponent(matched.id)}');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final StockBalancesState state = ref.watch(stockBalancesControllerProvider);
    final StockBalancesController controller = ref.read(
      stockBalancesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.stockBalances,
      PermissionAction.read,
    );

    return Column(
      children: <Widget>[
        _buildHeader(context),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _buildFilterSection(controller, l10n),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            canRead: canRead,
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Padding(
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
              l10n.stockBalanceLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(
    StockBalancesController controller,
    AppLocalizations l10n,
  ) {
    return Row(
      children: <Widget>[
        IconButton(
          onPressed: _scanBarcodeOrQr,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          tooltip: l10n.scanBarcodeOrQrTooltip,
        ),
        Expanded(
          child: SearchField(
            controller: _searchController,
            onChanged: controller.onSearchChanged,
            hintText: l10n.searchStockBalancesHint,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    StockBalancesState state, {
    required bool canRead,
  }) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<StockBalanceEntity> filteredStockBalances =
        state.filteredStockBalances;

    if (state.status == StockBalancesStatus.loading &&
        state.stockBalances.isEmpty) {
      return ReportEmptyState(
        onRefresh: _refreshWithCurrentSearch,
        child: const CircularProgressIndicator(),
      );
    }

    if (state.status == StockBalancesStatus.error &&
        state.stockBalances.isEmpty) {
      return ReportEmptyState(
        onRefresh: _refreshWithCurrentSearch,
        child: AppLoadErrorReporter(
          message:
              state.errorMessage ?? l10n.failedToLoadStockBalancesMessage,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                state.errorMessage ?? l10n.failedToLoadStockBalancesMessage,
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _refreshWithCurrentSearch,
                child: Text(l10n.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    if (state.stockBalances.isEmpty) {
      return ReportEmptyState(
        onRefresh: _refreshWithCurrentSearch,
        child: Text(l10n.noStockBalancesFoundMessage),
      );
    }

    if (filteredStockBalances.isEmpty) {
      return ReportEmptyState(
        onRefresh: _refreshWithCurrentSearch,
        child: Text(l10n.noStockBalancesMatchSearchMessage),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshWithCurrentSearch,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        itemCount:
            filteredStockBalances.length +
            1 +
            (state.isLoadingMore ? 1 : 0),
        itemBuilder: (BuildContext context, int index) {
          if (index == 0) {
            final BcnThemePalette palette = Theme.of(context).bcnPalette;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _TableHeader(
                headerBackground: palette.tableHeader,
                headerForeground: palette.onTableHeader,
              ),
            );
          }

          if (state.isLoadingMore &&
              index == filteredStockBalances.length + 1) {
            return const Padding(
              padding: EdgeInsets.only(top: 16, bottom: 4),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final StockBalanceEntity stock = filteredStockBalances[index - 1];
          final bool showDivider = index != filteredStockBalances.length;
          return _StockBalanceRow(
            stock: stock,
            quantity: _formatQuantity(stock.actualQty),
            showDivider: showDivider,
            canRead: canRead,
            onTap: canRead
                ? () => context.push(
                    '/stock-balances/${Uri.encodeComponent(stock.id)}',
                  )
                : null,
            onAction: (String action) => _onAction(context, action, stock),
          );
        },
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    StockBalanceEntity stock,
  ) async {
    if (action == 'view') {
      context.push('/stock-balances/${Uri.encodeComponent(stock.id)}');
    }
  }

  String _formatQuantity(double? value) {
    if (value == null) {
      return '-';
    }
    return _quantityFormat.format(value);
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({
    required this.headerBackground,
    required this.headerForeground,
  });

  final Color headerBackground;
  final Color headerForeground;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final TextStyle? headerStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(
          color: headerForeground,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        );

    return Container(
      decoration: BoxDecoration(
        color: headerBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Text(l10n.itemCodeLabel, style: headerStyle),
          ),
          Expanded(
            flex: 5,
            child: Text(l10n.warehouseLabel, style: headerStyle),
          ),
          Expanded(
            flex: 2,
            child: Text(
              l10n.qtyLabel,
              textAlign: TextAlign.right,
              style: headerStyle,
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _StockBalanceRow extends StatelessWidget {
  const _StockBalanceRow({
    required this.stock,
    required this.quantity,
    required this.showDivider,
    required this.canRead,
    required this.onAction,
    this.onTap,
  });

  final StockBalanceEntity stock;
  final String quantity;
  final bool showDivider;
  final bool canRead;
  final ValueChanged<String> onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String itemCode = stock.itemCode.trim().isEmpty ? stock.id : stock.itemCode;
    final String itemName = stock.itemName.trim().isEmpty ? '-' : stock.itemName.trim();
    final String warehouse = stock.warehouse.trim().isEmpty ? '-' : stock.warehouse.trim();

    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 11, 10, 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: showDivider
                    ? theme.colorScheme.outlineVariant
                    : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 4,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        itemCode,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        itemName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        warehouse,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      quantity,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (stock.uom.trim().isNotEmpty)
                      Text(
                        stock.uom.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 32,
                child: _StockBalanceActionButton(
                  canRead: canRead,
                  onAction: onAction,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockBalanceActionButton extends StatelessWidget {
  const _StockBalanceActionButton({
    required this.canRead,
    required this.onAction,
  });

  final bool canRead;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!canRead) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      tooltip: l10n.actionsLabel,
      icon: Icon(
        Icons.more_vert_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onSelected: onAction,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(value: 'view', child: Text(l10n.viewLabel)),
      ],
    );
  }
}
