import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/widgets/app_retry_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../../pos/presentation/widgets/pos_header.dart';
import '../../domain/entities/pop_models.dart';
import '../controllers/pop_cart_controller.dart';
import '../controllers/pop_catalog_controller.dart';
import '../controllers/pop_checkout_draft_controller.dart';
import '../widgets/pop_add_to_cart_sheet.dart';
import '../widgets/pop_information_sheet.dart';
import '../widgets/pop_item_card.dart';
import '../widgets/pop_item_tile.dart';

enum _PopCatalogLayout { list, card }

enum _PopCatalogSort { latest, nameAsc, nameDesc, codeAsc, codeDesc }

class PopPage extends ConsumerStatefulWidget {
  const PopPage({super.key});

  @override
  ConsumerState<PopPage> createState() => _PopPageState();
}

class _PopPageState extends ConsumerState<PopPage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  bool _showingInfoSheet = false;
  _PopCatalogLayout _catalogLayout = _PopCatalogLayout.list;
  _PopCatalogSort _sort = _PopCatalogSort.latest;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(popCatalogControllerProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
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
    final ScrollPosition position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _maybeLoadNextPage();
    }
  }

  void _maybeLoadNextPage() {
    final PopCatalogState currentState = ref.read(popCatalogControllerProvider);
    if (currentState.status == PopCatalogStatus.loading ||
        currentState.isLoadingMore ||
        !currentState.hasMore) {
      return;
    }
    ref.read(popCatalogControllerProvider.notifier).loadNextPage();
  }

  void _scheduleViewportFillIfNeeded(PopCatalogState state) {
    if (state.status == PopCatalogStatus.loading ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final ScrollPosition position = _scrollController.position;
      if (position.maxScrollExtent <= 0 && position.viewportDimension > 0) {
        _maybeLoadNextPage();
      }
    });
  }

  bool _hasRequiredCheckoutInfo(PopCheckoutDraft draft) {
    return draft.supplier.trim().isNotEmpty &&
        draft.company.trim().isNotEmpty &&
        draft.warehouse.trim().isNotEmpty &&
        draft.postingDate.trim().isNotEmpty &&
        draft.dueDate.trim().isNotEmpty &&
        draft.currency.trim().isNotEmpty;
  }

  double _totalAmount(List<PopCartEntry> entries) {
    return entries.fold<double>(
      0,
      (double sum, PopCartEntry entry) => sum + entry.total,
    );
  }

  Future<PopCheckoutDraft?> _showInformationSheet(
    PopCheckoutDraft initialDraft,
    List<PopCartEntry> cartEntries,
  ) async {
    if (_showingInfoSheet || !mounted) {
      return null;
    }
    _showingInfoSheet = true;
    try {
      return showModalBottomSheet<PopCheckoutDraft>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (BuildContext context) => PopInformationSheet(
          initialDraft: initialDraft,
          totalAmount: _totalAmount(cartEntries),
          title: 'User Information',
          submitLabel: 'Save Information',
        ),
      );
    } finally {
      _showingInfoSheet = false;
    }
  }

  Future<bool> _ensureCheckoutInfoBeforeAdding() async {
    await ref.read(popCheckoutDraftProvider.notifier).ensureReady();
    if (!mounted) {
      return false;
    }
    final PopCheckoutDraft initialDraft = ref.read(popCheckoutDraftProvider);
    if (_hasRequiredCheckoutInfo(initialDraft)) {
      return true;
    }
    final PopCheckoutDraft? updatedDraft = await _showInformationSheet(
      initialDraft,
      ref.read(popCartControllerProvider),
    );
    if (!mounted) {
      return false;
    }
    return _hasRequiredCheckoutInfo(
      updatedDraft ?? ref.read(popCheckoutDraftProvider),
    );
  }

  Future<void> _showAddToCartSheet(PopCatalogItem item) async {
    final bool hasInfo = await _ensureCheckoutInfoBeforeAdding();
    if (!mounted || !hasInfo) {
      return;
    }
    final PopCatalogItem preparedItem = await ref
        .read(popCatalogControllerProvider.notifier)
        .prepareItemForAdd(item);
    if (!mounted) {
      return;
    }
    final PopCartDraft? draft = await showModalBottomSheet<PopCartDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PopAddToCartSheet(item: preparedItem),
    );
    if (!mounted || draft == null) {
      return;
    }
    await ref
        .read(popCartControllerProvider.notifier)
        .addFromDraft(preparedItem, draft);
    if (!mounted) {
      return;
    }
    context.showAppSuccess('${preparedItem.displayName} added to POP cart.');
  }

  Future<void> _scanBarcodeOrQr() async {
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }
    final String normalized = code.trim();
    final PopCatalogItem? matched = await ref
        .read(popCatalogControllerProvider.notifier)
        .findByBarcodeOrCode(normalized);
    if (!mounted) {
      return;
    }
    if (matched == null) {
      context.showAppError(
        'No purchase item found for barcode or item code "$normalized".',
      );
      return;
    }
    await _showAddToCartSheet(matched);
  }

  Future<void> _refreshCatalog() async {
    await ref.read(popCatalogControllerProvider.notifier).refresh();
  }

  double _cartQuantityForItem(List<PopCartEntry> cartEntries, String itemId) {
    return cartEntries
        .where((PopCartEntry entry) => entry.item.id == itemId)
        .fold<double>(0, (double sum, PopCartEntry entry) => sum + entry.qty);
  }

  List<PopCatalogItem> _applyLocalFilters(
    List<PopCatalogItem> items,
    String query,
  ) {
    final String normalizedQuery = query.trim().toLowerCase();
    final String looseQuery = _normalizeLooseSearchValue(normalizedQuery);
    final List<PopCatalogItem> result = items
        .where(
          (PopCatalogItem item) =>
              normalizedQuery.isEmpty ||
              _matchesLocalSearch(item, normalizedQuery, looseQuery),
        )
        .toList(growable: false);
    if (_sort != _PopCatalogSort.latest) {
      result.sort(_compareItems);
    }
    return result;
  }

  bool _matchesLocalSearch(
    PopCatalogItem item,
    String normalizedQuery,
    String looseQuery,
  ) {
    final List<String> values = <String>[
      item.displayName,
      item.label,
      item.itemCode,
      item.barcode ?? '',
      item.displayItemGroup,
    ];
    for (final String value in values) {
      final String lowered = value.trim().toLowerCase();
      if (lowered.contains(normalizedQuery)) {
        return true;
      }
      if (looseQuery.isNotEmpty &&
          _normalizeLooseSearchValue(lowered).contains(looseQuery)) {
        return true;
      }
    }
    return false;
  }

  String _normalizeLooseSearchValue(String value) {
    return value.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  int _compareItems(PopCatalogItem a, PopCatalogItem b) {
    switch (_sort) {
      case _PopCatalogSort.latest:
        return 0;
      case _PopCatalogSort.nameAsc:
        return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
      case _PopCatalogSort.nameDesc:
        return b.displayName.toLowerCase().compareTo(a.displayName.toLowerCase());
      case _PopCatalogSort.codeAsc:
        return a.itemCode.toLowerCase().compareTo(b.itemCode.toLowerCase());
      case _PopCatalogSort.codeDesc:
        return b.itemCode.toLowerCase().compareTo(a.itemCode.toLowerCase());
    }
  }

  void _selectSort(_PopCatalogMenuAction action) {
    switch (action) {
      case _PopCatalogMenuAction.latest:
        setState(() => _sort = _PopCatalogSort.latest);
      case _PopCatalogMenuAction.nameAsc:
        setState(() => _sort = _PopCatalogSort.nameAsc);
      case _PopCatalogMenuAction.nameDesc:
        setState(() => _sort = _PopCatalogSort.nameDesc);
      case _PopCatalogMenuAction.codeAsc:
        setState(() => _sort = _PopCatalogSort.codeAsc);
      case _PopCatalogMenuAction.codeDesc:
        setState(() => _sort = _PopCatalogSort.codeDesc);
      case _PopCatalogMenuAction.refresh:
        _refreshCatalog();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final PopCatalogState state = ref.watch(popCatalogControllerProvider);
    final List<PopCartEntry> cartEntries = ref.watch(popCartControllerProvider);
    final session = ref.watch(authControllerProvider).session;
    final String baseUrl = session?.baseUrl.trim() ?? '';
    final List<String> itemGroups = state.itemGroups;
    final bool selectedGroupMissing =
        (state.itemGroup ?? '').trim().isNotEmpty &&
        !itemGroups.contains(state.itemGroup);
    if (selectedGroupMissing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(popCatalogControllerProvider.notifier).onItemGroupChanged(null);
        }
      });
    }
    final List<PopCatalogItem> visibleItems = _applyLocalFilters(
      state.items,
      state.query,
    );
    if (visibleItems.isNotEmpty || state.isLoadingMore) {
      _scheduleViewportFillIfNeeded(state);
    }

    return Column(
      children: <Widget>[
        PosHeader(
          title: l10n.purchaseLabel,
          cartCount: cartEntries.length,
          onMenuTap: () => Scaffold.of(context).openDrawer(),
          onCartTap: () => context.push('/pop/cart'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: _scanBarcodeOrQr,
                icon: const Icon(Icons.qr_code_scanner_rounded),
              ),
              Expanded(
                child: SearchField(
                  controller: _searchController,
                  hintText: 'Search POP items by code, name, barcode...',
                  onChanged: (String value) {
                    final PopCatalogController controller = ref.read(
                      popCatalogControllerProvider.notifier,
                    );
                    if (value.trim().isEmpty) {
                      controller.clearSearch();
                      return;
                    }
                    controller.onSearchChanged(value);
                  },
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<_PopCatalogMenuAction>(
                tooltip: 'Sort',
                onSelected: _selectSort,
                itemBuilder: (BuildContext context) =>
                    _popCatalogMenuChoices
                        .map(
                          (_PopMenuChoice choice) =>
                              PopupMenuItem<_PopCatalogMenuAction>(
                            value: choice.action,
                            child: Text(choice.label),
                          ),
                        )
                        .toList(growable: false),
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.tune_rounded, size: 22),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: SegmentedButton<_PopCatalogLayout>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    textStyle: WidgetStatePropertyAll<TextStyle?>(
                      Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  segments: const <ButtonSegment<_PopCatalogLayout>>[
                    ButtonSegment<_PopCatalogLayout>(
                      value: _PopCatalogLayout.list,
                      icon: Icon(Icons.list_rounded),
                      label: Text('List View'),
                    ),
                    ButtonSegment<_PopCatalogLayout>(
                      value: _PopCatalogLayout.card,
                      icon: Icon(Icons.grid_view_rounded),
                      label: Text('Card View'),
                    ),
                  ],
                  selected: <_PopCatalogLayout>{_catalogLayout},
                  onSelectionChanged: (Set<_PopCatalogLayout> values) {
                    setState(() => _catalogLayout = values.first);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _PopGroupChipBar(
            itemGroups: itemGroups,
            selectedItemGroup: state.itemGroup,
            onAllSelected: () {
              ref.read(popCatalogControllerProvider.notifier).onItemGroupChanged(
                    null,
                  );
            },
            onItemGroupChanged: (String? value) {
              ref.read(popCatalogControllerProvider.notifier).onItemGroupChanged(
                    value,
                  );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildCatalogView(
            context: context,
            state: state,
            visibleItems: visibleItems,
            baseUrl: baseUrl,
            cartEntries: cartEntries,
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogView({
    required BuildContext context,
    required PopCatalogState state,
    required List<PopCatalogItem> visibleItems,
    required String baseUrl,
    required List<PopCartEntry> cartEntries,
  }) {
    final bool updatingVisibleItems =
        state.status == PopCatalogStatus.loading && state.items.isNotEmpty;

    if (state.status == PopCatalogStatus.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == PopCatalogStatus.error && state.items.isEmpty) {
      return Center(
        child: AppRetryState(
          message: state.errorMessage ?? 'Unable to load POP items.',
          onRetry: () => ref.read(popCatalogControllerProvider.notifier).loadInitial(),
        ),
      );
    }
    if (visibleItems.isEmpty) {
      final bool filteringByGroup = (state.itemGroup ?? '').trim().isNotEmpty;
      return Center(
        child: Text(
          state.query.trim().isEmpty && !filteringByGroup
              ? 'No POP items found.'
              : 'No POP items matched the current filters.',
        ),
      );
    }

    if (_catalogLayout == _PopCatalogLayout.list) {
      return RefreshIndicator(
        onRefresh: _refreshCatalog,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          children: <Widget>[
            if (state.isRefreshing || updatingVisibleItems)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: _PopCatalogLoadingState(),
              ),
            ...visibleItems.map(
              (PopCatalogItem item) => PopItemTile(
                item: item,
                baseUrl: baseUrl,
                cartQuantity: _cartQuantityForItem(cartEntries, item.id),
                onAddTap: () => _showAddToCartSheet(item),
              ),
            ),
            if (state.isLoadingMore) const _PopCatalogPagingIndicator(),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int crossAxisCount = width >= 1100
            ? 4
            : width >= 780
                ? 3
                : 2;
        final double mainAxisExtent = width >= 780 ? 286 : 262;
        return RefreshIndicator(
          onRefresh: _refreshCatalog,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                sliver: SliverToBoxAdapter(
                  child: state.isRefreshing || updatingVisibleItems
                      ? const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: _PopCatalogLoadingState(),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: mainAxisExtent,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      final PopCatalogItem item = visibleItems[index];
                      return PopItemCard(
                        item: item,
                        baseUrl: baseUrl,
                        cartQuantity: _cartQuantityForItem(cartEntries, item.id),
                        onAddTap: () => _showAddToCartSheet(item),
                      );
                    },
                    childCount: visibleItems.length,
                  ),
                ),
              ),
              if (state.isLoadingMore)
                const SliverToBoxAdapter(child: _PopCatalogPagingIndicator()),
            ],
          ),
        );
      },
    );
  }
}

enum _PopCatalogMenuAction { latest, nameAsc, nameDesc, codeAsc, codeDesc, refresh }

class _PopMenuChoice {
  const _PopMenuChoice({
    required this.action,
    required this.label,
  });

  final _PopCatalogMenuAction action;
  final String label;
}

const List<_PopMenuChoice> _popCatalogMenuChoices = <_PopMenuChoice>[
  _PopMenuChoice(
    action: _PopCatalogMenuAction.latest,
    label: 'Newest First',
  ),
  _PopMenuChoice(
    action: _PopCatalogMenuAction.nameAsc,
    label: 'Item Name A-Z',
  ),
  _PopMenuChoice(
    action: _PopCatalogMenuAction.nameDesc,
    label: 'Item Name Z-A',
  ),
  _PopMenuChoice(
    action: _PopCatalogMenuAction.codeAsc,
    label: 'Item Code A-Z',
  ),
  _PopMenuChoice(
    action: _PopCatalogMenuAction.codeDesc,
    label: 'Item Code Z-A',
  ),
  _PopMenuChoice(
    action: _PopCatalogMenuAction.refresh,
    label: 'Refresh',
  ),
];

class _PopCatalogLoadingState extends StatelessWidget {
  const _PopCatalogLoadingState();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: colors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Updating POP items...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PopCatalogPagingIndicator extends StatelessWidget {
  const _PopCatalogPagingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(0, 4, 0, 20),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
    );
  }
}

class _PopGroupChipBar extends StatelessWidget {
  const _PopGroupChipBar({
    required this.itemGroups,
    required this.selectedItemGroup,
    required this.onAllSelected,
    required this.onItemGroupChanged,
  });

  final List<String> itemGroups;
  final String? selectedItemGroup;
  final VoidCallback onAllSelected;
  final ValueChanged<String?> onItemGroupChanged;

  @override
  Widget build(BuildContext context) {
    final TextStyle chipLabelStyle =
        Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ) ??
            const TextStyle(fontWeight: FontWeight.w700);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('All', style: chipLabelStyle),
              selected: selectedItemGroup == null,
              onSelected: (_) => onAllSelected(),
            ),
          ),
          ...itemGroups.map(
            (String group) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(group, style: chipLabelStyle),
                selected: selectedItemGroup == group,
                onSelected: (_) => onItemGroupChanged(group),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
