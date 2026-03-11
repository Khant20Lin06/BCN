import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/utils/number_display.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../domain/entities/item_price_entity.dart';
import '../controllers/item_prices_controller.dart';
import '../state/item_prices_state.dart';

class ItemPriceListPage extends ConsumerStatefulWidget {
  const ItemPriceListPage({super.key});

  @override
  ConsumerState<ItemPriceListPage> createState() => _ItemPriceListPageState();
}

class _ItemPriceListPageState extends ConsumerState<ItemPriceListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(itemPricesControllerProvider.notifier).loadItemPrices();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ItemPricesState state = ref.watch(itemPricesControllerProvider);
    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );
    final session = ref.watch(authControllerProvider).session;
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.create,
    );
    final bool canWrite = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
      PermissionAction.write,
    );
    final bool canDelete = AppPermissionResolver.can(
      session,
      AppModule.itemPrices,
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
                  'Item Prices',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
              ),
              if (canCreate)
                FilledButton.icon(
                  onPressed: () => context.push('/item-prices/new'),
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
    ItemPricesState state, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) {
    final ItemPricesController controller = ref.read(
      itemPricesControllerProvider.notifier,
    );

    if (state.status == ItemPricesStatus.loading && state.itemPrices.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == ItemPricesStatus.error && state.itemPrices.isEmpty) {
      return AppLoadErrorReporter(
        message: state.errorMessage ?? 'Failed to load item prices',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(state.errorMessage ?? 'Failed to load item prices'),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: controller.loadItemPrices,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.itemPrices.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No item prices found. Tap Add to create one.'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.loadItemPrices,
      child: ListView(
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
                const _ItemPriceTableHeader(),
                ...List<Widget>.generate(state.itemPrices.length, (int index) {
                  final ItemPriceEntity itemPrice = state.itemPrices[index];
                  return Column(
                    children: <Widget>[
                      _ItemPriceListRow(
                        itemPrice: itemPrice,
                        canRead: canRead,
                        canWrite: canWrite,
                        canDelete: canDelete,
                        onTap: canRead
                            ? () => context.push(
                                '/item-prices/${Uri.encodeComponent(itemPrice.id)}',
                              )
                            : null,
                        onAction: (String action) => _onAction(
                          context,
                          action,
                          itemPrice,
                          canRead: canRead,
                          canWrite: canWrite,
                          canDelete: canDelete,
                        ),
                      ),
                      if (index != state.itemPrices.length - 1)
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
    ItemPriceEntity itemPrice, {
    required bool canRead,
    required bool canWrite,
    required bool canDelete,
  }) async {
    switch (action) {
      case 'view':
        if (canRead) {
          context.push('/item-prices/${Uri.encodeComponent(itemPrice.id)}');
        }
        return;
      case 'edit':
        if (canWrite) {
          context.push(
            '/item-prices/${Uri.encodeComponent(itemPrice.id)}/edit',
          );
        }
        return;
      case 'delete':
        if (canDelete) {
          await _confirmDelete(context, itemPrice);
        }
        return;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ItemPriceEntity itemPrice,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Item Price'),
          content: Text('Delete price record ${itemPrice.id}?'),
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
        .read(itemPricesControllerProvider.notifier)
        .deleteItemPrice(itemPrice.id);
    if (!context.mounted) {
      return;
    }

    if (failure == null) {
      context.showAppSuccess('Item price deleted.');
    } else {
      context.showAppFailure(failure);
    }
  }
}

class _ItemPriceTableHeader extends StatelessWidget {
  const _ItemPriceTableHeader();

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
          Expanded(flex: 4, child: Text('Item', style: headerStyle)),
          Expanded(flex: 3, child: Text('Price List', style: headerStyle)),
          Expanded(flex: 3, child: Text('Rate', style: headerStyle)),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _ItemPriceListRow extends StatelessWidget {
  const _ItemPriceListRow({
    required this.itemPrice,
    required this.canRead,
    required this.canWrite,
    required this.canDelete,
    required this.onAction,
    this.onTap,
  });

  final ItemPriceEntity itemPrice;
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
    final TextStyle idStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurfaceVariant,
      letterSpacing: 0.2,
    );
    final TextStyle valueStyle = theme.textTheme.labelMedium!.copyWith(
      fontWeight: FontWeight.w700,
      color: theme.colorScheme.onSurface,
    );
    final TextStyle secondaryStyle = theme.textTheme.labelSmall!.copyWith(
      fontWeight: FontWeight.w600,
      color: theme.colorScheme.onSurfaceVariant,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    itemPrice.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _itemSecondaryText(itemPrice),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: idStyle,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: _ItemPriceInfoCell(
                primary: itemPrice.priceList.trim().isEmpty
                    ? '-'
                    : itemPrice.priceList.trim(),
                secondary: _priceListSecondary(itemPrice),
                valueStyle: valueStyle,
                secondaryStyle: secondaryStyle,
              ),
            ),
            Expanded(
              flex: 3,
              child: _ItemPriceInfoCell(
                primary: _rateText(itemPrice),
                secondary: _rateSecondary(itemPrice),
                valueStyle: valueStyle.copyWith(
                  color: theme.colorScheme.primary,
                ),
                secondaryStyle: secondaryStyle,
              ),
            ),
            SizedBox(
              width: 32,
              child: _ItemPriceActionButton(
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

  String _itemSecondaryText(ItemPriceEntity itemPrice) {
    final String itemName = itemPrice.itemName.trim();
    if (itemName.isNotEmpty && itemName != itemPrice.displayName) {
      return itemName;
    }
    final String uom = itemPrice.uom.trim();
    if (uom.isNotEmpty) {
      return uom;
    }
    return itemPrice.id;
  }

  String _priceListSecondary(ItemPriceEntity itemPrice) {
    final String currency = itemPrice.currency.trim();
    final String uom = itemPrice.uom.trim();
    if (currency.isNotEmpty && uom.isNotEmpty) {
      return '$currency | $uom';
    }
    if (currency.isNotEmpty) {
      return currency;
    }
    if (uom.isNotEmpty) {
      return uom;
    }
    return '-';
  }

  String _rateText(ItemPriceEntity itemPrice) {
    final String rate = NumberDisplay.amount(itemPrice.priceListRate);
    final String currency = itemPrice.currency.trim();
    if (rate == '-' || currency.isEmpty) {
      return rate;
    }
    return '$currency $rate';
  }

  String _rateSecondary(ItemPriceEntity itemPrice) {
    final String validFrom = _formatDate(itemPrice.validFrom);
    if (validFrom == '-') {
      return itemPrice.id;
    }
    return validFrom;
  }

  String _formatDate(DateTime? value) {
    if (value == null) {
      return '-';
    }
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}

class _ItemPriceInfoCell extends StatelessWidget {
  const _ItemPriceInfoCell({
    required this.primary,
    required this.valueStyle,
    required this.secondaryStyle,
    this.secondary,
  });

  final String primary;
  final String? secondary;
  final TextStyle valueStyle;
  final TextStyle secondaryStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          primary,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: valueStyle,
        ),
        if ((secondary ?? '').trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            secondary!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondaryStyle,
          ),
        ],
      ],
    );
  }
}

class _ItemPriceActionButton extends StatelessWidget {
  const _ItemPriceActionButton({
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
    if (!canRead && !canWrite && !canDelete) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      tooltip: 'Actions',
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: onAction,
      itemBuilder: (BuildContext context) {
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
        if (canDelete) {
          entries.add(
            const PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
          );
        }
        return entries;
      },
    );
  }
}
