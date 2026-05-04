import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/stock_taking_entity.dart';
import '../controllers/stock_taking_controller.dart';
import '../state/stock_takings_state.dart';

class StockTakingListPage extends ConsumerStatefulWidget {
  const StockTakingListPage({super.key});

  @override
  ConsumerState<StockTakingListPage> createState() =>
      _StockTakingListPageState();
}

class _StockTakingListPageState extends ConsumerState<StockTakingListPage> {
  static final NumberFormat _numberFormat = NumberFormat('#,##0.##');

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(stockTakingsListControllerProvider.notifier).loadStockTakings();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcodeOrQr() async {
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }

    final String normalized = code.trim();
    _searchController.text = normalized;
    await ref
        .read(stockTakingsListControllerProvider.notifier)
        .searchNow(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final StockTakingsState state = ref.watch(stockTakingsListControllerProvider);
    final StockTakingsListController controller = ref.read(
      stockTakingsListControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.stockTaking,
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
              Expanded(
                child: Text(
                  l10n.stockTakingTitle,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => _openCreateForm(context),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.addLabel),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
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
                  hintText: l10n.searchStockTakingsHint,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildBody(
            context,
            state,
            l10n: l10n,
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
    StockTakingsState state, {
    required AppLocalizations l10n,
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final StockTakingsListController controller = ref.read(
      stockTakingsListControllerProvider.notifier,
    );

    if (state.status == StockTakingsStatus.loading &&
        state.stockTakings.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == StockTakingsStatus.error && state.stockTakings.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? l10n.failedToLoadStockTakingsMessage,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  state.errorMessage ?? l10n.failedToLoadStockTakingsMessage,
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadStockTakings,
                  child: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.stockTakings.isEmpty) {
      final String message = state.hasActiveFilters
          ? l10n.noStockTakingsMatchSearchMessage
          : l10n.noStockTakingsFoundMessage;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadStockTakings,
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
                const _StockTakingTableHeader(),
                ...List<Widget>.generate(state.stockTakings.length, (int index) {
                  final StockTakingEntity stockTaking = state.stockTakings[index];
                  return Column(
                    children: <Widget>[
                      _StockTakingListRow(
                        stockTaking: stockTaking,
                        stockBalanceText: _formatNumber(stockTaking.stockBalance),
                        groundQtyText: _formatNumber(stockTaking.groundQty),
                        statusLabel: _statusLabel(context, stockTaking),
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => _openDetail(context, stockTaking.id)
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          stockTaking,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.stockTakings.length - 1)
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

  String _formatNumber(double? value) {
    if (value == null) {
      return '-';
    }
    return _numberFormat.format(value);
  }

  String _statusLabel(BuildContext context, StockTakingEntity entity) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (entity.isSubmitted) {
      return l10n.submittedLabel;
    }
    if (entity.isCancelled) {
      return l10n.cancelledLabel;
    }
    return l10n.draftLabel;
  }

  Future<void> _openCreateForm(BuildContext context) async {
    final bool? changed = await context.push<bool>('/stock-taking/new');
    if (changed == true && mounted) {
      await ref
          .read(stockTakingsListControllerProvider.notifier)
          .loadStockTakings();
    }
  }

  Future<void> _openDetail(BuildContext context, String id) async {
    final bool? changed = await context.push<bool>(
      '/stock-taking/${Uri.encodeComponent(id)}',
    );
    if (changed == true && mounted) {
      await ref
          .read(stockTakingsListControllerProvider.notifier)
          .loadStockTakings();
    }
  }

  Future<void> _onAction(
    BuildContext context,
    String action,
    StockTakingEntity stockTaking, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          await _openDetail(context, stockTaking.id);
        }
        return;
      case 'edit':
        if (canWrite) {
          final bool? changed = await context.push<bool>(
            '/stock-taking/${Uri.encodeComponent(stockTaking.id)}/edit',
          );
          if (changed == true && mounted) {
            await ref
                .read(stockTakingsListControllerProvider.notifier)
                .loadStockTakings();
          }
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, stockTaking);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    StockTakingEntity stockTaking,
  ) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.deleteStockTakingTitle),
          content: Text(
            l10n.deleteStockTakingConfirmationMessage(stockTaking.id),
          ),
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

    final Failure? failure = await ref
        .read(stockTakingControllerProvider)
        .deleteStockTaking(stockTaking.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      await ref
          .read(stockTakingsListControllerProvider.notifier)
          .loadStockTakings();
      if (!context.mounted) {
        return;
      }
      context.showAppSuccess(l10n.stockTakingDeletedMessage);
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _StockTakingTableHeader extends StatelessWidget {
  const _StockTakingTableHeader();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
          Expanded(flex: 3, child: Text(l10n.itemCodeLabel, style: headerStyle)),
          Expanded(flex: 3, child: Text(l10n.warehouseLabel, style: headerStyle)),
          Expanded(
            flex: 2,
            child: Text(
              l10n.groundQtyLabel,
              textAlign: TextAlign.right,
              style: headerStyle,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              l10n.stockBalanceLabel,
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

class _StockTakingListRow extends StatelessWidget {
  const _StockTakingListRow({
    required this.stockTaking,
    required this.stockBalanceText,
    required this.groundQtyText,
    required this.statusLabel,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final StockTakingEntity stockTaking;
  final String stockBalanceText;
  final String groundQtyText;
  final String statusLabel;
  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final VoidCallback? onTap;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle titleStyle = theme.textTheme.titleSmall!.copyWith(
      fontWeight: FontWeight.w800,
      height: 1.1,
    );
    final TextStyle subtitleStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurfaceVariant,
      letterSpacing: 0.2,
    );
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
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    stockTaking.itemCode.trim().isEmpty
                        ? '-'
                        : stockTaking.itemCode.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subtitleStyle,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      stockTaking.warehouse.trim().isEmpty
                          ? '-'
                          : stockTaking.warehouse.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: valueStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      stockTaking.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                groundQtyText,
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                stockBalanceText,
                textAlign: TextAlign.right,
                style: valueStyle,
              ),
            ),
            SizedBox(
              width: 32,
              child: _StockTakingActionButton(
                canRead: canRead,
                canWrite: canWrite,
                canDelete: canDelete,
                onAction: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockTakingActionButton extends StatelessWidget {
  const _StockTakingActionButton({
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
  });

  final bool canRead;
  final bool canWrite;
  final bool canDelete;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<PopupMenuEntry<String>> entries = <PopupMenuEntry<String>>[];
    if (canRead) {
      entries.add(
        PopupMenuItem<String>(value: 'view', child: Text(l10n.viewLabel)),
      );
    }
    if (canWrite) {
      entries.add(
        PopupMenuItem<String>(value: 'edit', child: Text(l10n.editLabel)),
      );
    }
    if (canDelete) {
      entries.add(
        PopupMenuItem<String>(value: 'delete', child: Text(l10n.deleteLabel)),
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
