import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/permissions/app_permission_resolver.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/item_entity.dart';
import '../../domain/value_objects/item_query.dart';
import '../controllers/items_controller.dart';
import '../state/items_state.dart';
import '../widgets/item_cart_card.dart';
import '../widgets/filter_chip_bar.dart';
import '../widgets/item_list_tile.dart';
import '../widgets/search_field.dart';
import 'item_detail_page.dart';
import 'item_scan_page.dart';

class ItemListPage extends ConsumerStatefulWidget {
  const ItemListPage({super.key});

  @override
  ConsumerState<ItemListPage> createState() => _ItemListPageState();
}

class _ItemListPageState extends ConsumerState<ItemListPage> {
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
    _scrollController = ScrollController();
    _scrollController.addListener(_handleScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(itemsControllerProvider.notifier).loadInitial();
      _liveRefreshBinding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: ref.read(authControllerProvider).session,
        doctype: 'Item',
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await ref.read(itemsControllerProvider.notifier).refresh();
        },
      );
      unawaited(_liveRefreshBinding?.attach());
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _liveRefreshBinding?.dispose();
    _searchController.dispose();
    _scrollController.dispose();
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

  Future<void> _scanBarcodeOrQr() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }

    final String normalized = code.trim();
    setState(() {
      _visibleCount = _pageSize;
      _searchController.text = normalized;
    });
    final ItemsController controller = ref.read(itemsControllerProvider.notifier);
    controller.onSearchChanged(normalized);

    final String? matchedItemId = await controller.findExactItemIdForBarcodeOrCode(
      normalized,
    );
    if (!mounted) {
      return;
    }
    if (matchedItemId == null || matchedItemId.trim().isEmpty) {
      context.showAppError(l10n.noItemFoundForBarcodeMessage(normalized));
      return;
    }

    final bool isTablet = MediaQuery.sizeOf(context).width >= 840;
    if (isTablet) {
      controller.selectItem(matchedItemId);
      return;
    }

    context.push('/items/$matchedItemId');
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) {
      return;
    }
    final ItemsState currentState = ref.read(itemsControllerProvider);
    if (_visibleCount < currentState.items.length) {
      setState(() {
        _visibleCount += _pageSize;
      });
      return;
    }

    if (!currentState.hasMore ||
        currentState.status == ItemsStatus.loading ||
        currentState.status == ItemsStatus.paginating) {
      return;
    }

    _isLoadingMore = true;
    try {
      final int beforeCount = currentState.items.length;
      await ref.read(itemsControllerProvider.notifier).loadNextPage();
      if (!mounted) {
        return;
      }

      final ItemsState refreshedState = ref.read(itemsControllerProvider);
      if (refreshedState.items.length > beforeCount) {
        setState(() {
          _visibleCount += _pageSize;
        });
      }
    } finally {
      _isLoadingMore = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ItemsState state = ref.watch(itemsControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final String baseUrl = session?.baseUrl.trim() ?? '';
    final bool canRead = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.read,
    );
    final bool canCreate = AppPermissionResolver.can(
      session,
      AppModule.items,
      PermissionAction.create,
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isTablet = constraints.maxWidth >= 840;
        final List<ItemEntity> visibleItems = state.items
            .take(_visibleCount)
            .toList(growable: false);

        final Widget listPane = _ListPane(
          state: state,
          visibleItems: visibleItems,
          searchController: _searchController,
          scrollController: _scrollController,
          onMenuTap: () => Scaffold.of(context).openDrawer(),
          onScanTap: _scanBarcodeOrQr,
          onAddTap: () => context.push('/items/new'),
          canRead: canRead,
          canCreate: canCreate,
          onRetry: () =>
              ref.read(itemsControllerProvider.notifier).loadInitial(),
          onRefresh: () async {
            setState(() {
              _visibleCount = _pageSize;
            });
            await ref.read(itemsControllerProvider.notifier).refresh();
          },
          onSearch: (String value) {
            setState(() {
              _visibleCount = _pageSize;
            });
            ref.read(itemsControllerProvider.notifier).onSearchChanged(value);
          },
          baseUrl: baseUrl,
          onViewModeChanged: (ItemListViewMode mode) {
            ref.read(itemsControllerProvider.notifier).onViewModeChanged(mode);
          },
          onAllSelected: () {
            setState(() {
              _visibleCount = _pageSize;
            });
            ref
                .read(itemsControllerProvider.notifier)
                .onFilterChipChanged(showDisabled: false);
          },
          onItemGroupChanged: (String? group) {
            setState(() {
              _visibleCount = _pageSize;
            });
            ref
                .read(itemsControllerProvider.notifier)
                .onFilterChipChanged(itemGroup: group, showDisabled: false);
          },
          onDisabledSelected: () {
            setState(() {
              _visibleCount = _pageSize;
            });
            ref
                .read(itemsControllerProvider.notifier)
                .onFilterChipChanged(showDisabled: true);
          },
          onSortChanged: ({
            required ItemSortField field,
            required bool ascending,
          }) {
            setState(() {
              _visibleCount = _pageSize;
            });
            ref
                .read(itemsControllerProvider.notifier)
                .onSortChanged(field: field, ascending: ascending);
          },
          onSelect: (String id) {
            if (isTablet) {
              ref.read(itemsControllerProvider.notifier).selectItem(id);
            } else {
              context.push('/items/$id');
            }
          },
        );

        if (!isTablet) {
          return listPane;
        }

        final double listPaneWidth = (constraints.maxWidth * 0.4).clamp(
          360.0,
          420.0,
        );

        return Row(
          children: <Widget>[
            SizedBox(width: listPaneWidth, child: listPane),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            Expanded(
              child: state.selectedItemId == null
                  ? _PlaceholderDetail(message: l10n.selectItemToSeeDetailsMessage)
                  : ItemDetailPage(
                      itemId: state.selectedItemId!,
                      embedded: true,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ListPane extends StatelessWidget {
  const _ListPane({
    required this.state,
    required this.visibleItems,
    required this.searchController,
    required this.scrollController,
    required this.onMenuTap,
    required this.onScanTap,
    required this.onAddTap,
    required this.canRead,
    required this.canCreate,
    required this.onRetry,
    required this.onRefresh,
    required this.onSearch,
    required this.baseUrl,
    required this.onViewModeChanged,
    required this.onAllSelected,
    required this.onItemGroupChanged,
    required this.onDisabledSelected,
    required this.onSortChanged,
    required this.onSelect,
  });

  final ItemsState state;
  final List<ItemEntity> visibleItems;
  final TextEditingController searchController;
  final ScrollController scrollController;
  final VoidCallback onMenuTap;
  final Future<void> Function() onScanTap;
  final VoidCallback onAddTap;
  final bool canRead;
  final bool canCreate;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onSearch;
  final String baseUrl;
  final ValueChanged<ItemListViewMode> onViewModeChanged;
  final VoidCallback onAllSelected;
  final ValueChanged<String?> onItemGroupChanged;
  final VoidCallback onDisabledSelected;
  final void Function({required ItemSortField field, required bool ascending})
  onSortChanged;
  final ValueChanged<String> onSelect;

  static const List<_SortChoice> _sortChoices = <_SortChoice>[
    _SortChoice(
      labelKey: _SortLabelKey.itemNameAsc,
      field: ItemSortField.itemName,
      ascending: true,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.itemNameDesc,
      field: ItemSortField.itemName,
      ascending: false,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.itemCodeAsc,
      field: ItemSortField.itemCode,
      ascending: true,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.itemCodeDesc,
      field: ItemSortField.itemCode,
      ascending: false,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.priceAsc,
      field: ItemSortField.price,
      ascending: true,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.priceDesc,
      field: ItemSortField.price,
      ascending: false,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.qtyAsc,
      field: ItemSortField.qty,
      ascending: true,
    ),
    _SortChoice(
      labelKey: _SortLabelKey.qtyDesc,
      field: ItemSortField.qty,
      ascending: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool compactHeader = MediaQuery.sizeOf(context).width < 360;
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: compactHeader
              ? Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: onMenuTap,
                          icon: const Icon(Icons.menu_rounded),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.itemsLabel,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (canCreate)
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: onAddTap,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l10n.addLabel),
                        ),
                      ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: onMenuTap,
                      icon: const Icon(Icons.menu_rounded),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.itemsLabel,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (canCreate)
                      FilledButton.icon(
                        onPressed: onAddTap,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.addLabel),
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool compactSearch = constraints.maxWidth < 360;
              final Widget sortButton = PopupMenuButton<_SortChoice>(
                tooltip: l10n.sortLabel,
                onSelected: (_SortChoice value) {
                  onSortChanged(field: value.field, ascending: value.ascending);
                },
                itemBuilder: (BuildContext context) => _sortChoices
                    .map(
                      (_SortChoice choice) => PopupMenuItem<_SortChoice>(
                        value: choice,
                        child: Text(choice.label(context)),
                      ),
                    )
                    .toList(growable: false),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    Icons.tune_rounded,
                    size: 22,
                    color: Theme.of(context).iconTheme.color,
                  ),
                ),
              );

              if (compactSearch) {
                return Column(
                  children: <Widget>[
                    SearchField(
                      controller: searchController,
                      hintText: l10n.searchItemsHint,
                      onChanged: onSearch,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        IconButton(
                          onPressed: onScanTap,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          tooltip: l10n.scanBarcodeOrQrTooltip,
                        ),
                        const Spacer(),
                        sortButton,
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: <Widget>[
                  IconButton(
                    onPressed: onScanTap,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    tooltip: l10n.scanBarcodeOrQrTooltip,
                  ),
                  Expanded(
                    child: SearchField(
                      controller: searchController,
                      hintText: l10n.searchItemsHint,
                      onChanged: onSearch,
                    ),
                  ),
                  const SizedBox(width: 6),
                  sortButton,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: SegmentedButton<ItemListViewMode>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    textStyle: WidgetStatePropertyAll<TextStyle?>(
                      Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  segments: <ButtonSegment<ItemListViewMode>>[
                    ButtonSegment<ItemListViewMode>(
                      value: ItemListViewMode.list,
                      icon: Icon(Icons.list_rounded),
                      label: Text(l10n.listViewLabel),
                    ),
                    ButtonSegment<ItemListViewMode>(
                      value: ItemListViewMode.cart,
                      icon: Icon(Icons.grid_view_rounded),
                      label: Text(l10n.cardViewLabel),
                    ),
                  ],
                  selected: <ItemListViewMode>{state.viewMode},
                  onSelectionChanged: (Set<ItemListViewMode> values) {
                    final ItemListViewMode mode = values.first;
                    onViewModeChanged(mode);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FilterChipBar(
            itemGroups: state.itemGroups,
            selectedItemGroup: state.query.itemGroup,
            showDisabled: state.query.disabled == true,
            onAllSelected: onAllSelected,
            onItemGroupChanged: onItemGroupChanged,
            onDisabledSelected: onDisabledSelected,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(child: _buildBody(context)),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String activeSearch = (state.query.search ?? '').trim();
    final bool hasActiveSearch = activeSearch.isNotEmpty;

    if (state.status == ItemsStatus.loading && state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(),
              const SizedBox(height: 12),
              Text(
                hasActiveSearch
                    ? l10n.searchingItemsForMessage(activeSearch)
                    : l10n.loadingItemsLabel,
              ),
            ],
          ),
        ),
      );
    }

    if (state.status == ItemsStatus.error && state.items.isEmpty) {
      final String message = state.errorMessage ?? l10n.failedToLoadItemsMessage;
      return AppLoadErrorReporter(
        message: message,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(message),
                const SizedBox(height: 10),
                FilledButton(onPressed: onRetry, child: Text(l10n.retryLabel)),
              ],
            ),
          ),
        ),
      );
    }

    if (state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            hasActiveSearch
                ? l10n.noItemsMatchSearchMessage
                : l10n.noItemsFoundMessage,
          ),
        ),
      );
    }

    if (state.viewMode == ItemListViewMode.cart) {
      return _buildCartView();
    }

    return _buildListView(context);
  }

  Widget _buildListView(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        children: <Widget>[
          ...visibleItems.map((ItemEntity item) {
            return ItemListTile(
              item: item,
              baseUrl: baseUrl,
              onTap: canRead ? () => onSelect(item.id) : null,
            );
          }),
          if (state.status == ItemsStatus.paginating)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
        ],
      ),
    );
  }

  Widget _buildCartView() {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        controller: scrollController,
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 226,
              ),
              delegate: SliverChildBuilderDelegate((
                BuildContext context,
                int index,
              ) {
                final ItemEntity item = visibleItems[index];
                return ItemCartCard(
                  item: item,
                  baseUrl: baseUrl,
                  onTap: canRead ? () => onSelect(item.id) : null,
                );
              }, childCount: visibleItems.length),
            ),
          ),
          if (state.status == ItemsStatus.paginating)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(12, 0, 12, 20),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            ),
        ],
      ),
    );
  }
}

class _SortChoice {
  const _SortChoice({
    required this.labelKey,
    required this.field,
    required this.ascending,
  });

  final _SortLabelKey labelKey;
  final ItemSortField field;
  final bool ascending;

  String label(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    switch (labelKey) {
      case _SortLabelKey.itemNameAsc:
        return l10n.sortItemNameAscLabel;
      case _SortLabelKey.itemNameDesc:
        return l10n.sortItemNameDescLabel;
      case _SortLabelKey.itemCodeAsc:
        return l10n.sortItemCodeAscLabel;
      case _SortLabelKey.itemCodeDesc:
        return l10n.sortItemCodeDescLabel;
      case _SortLabelKey.priceAsc:
        return l10n.sortPriceLowHighLabel;
      case _SortLabelKey.priceDesc:
        return l10n.sortPriceHighLowLabel;
      case _SortLabelKey.qtyAsc:
        return l10n.sortQtyLowHighLabel;
      case _SortLabelKey.qtyDesc:
        return l10n.sortQtyHighLowLabel;
    }
  }
}

class _PlaceholderDetail extends StatelessWidget {
  const _PlaceholderDetail({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

enum _SortLabelKey {
  itemNameAsc,
  itemNameDesc,
  itemCodeAsc,
  itemCodeDesc,
  priceAsc,
  priceDesc,
  qtyAsc,
  qtyDesc,
}
