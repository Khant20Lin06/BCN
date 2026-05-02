import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../core/widgets/app_retry_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../items/presentation/state/items_state.dart';
import '../../../items/presentation/widgets/filter_chip_bar.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../../pos/domain/entities/pos_cart_models.dart';
import '../../../pos/presentation/controllers/pos_catalog_controller.dart';
import '../../../pos/presentation/widgets/pos_add_to_cart_sheet.dart';
import '../../../pos/presentation/widgets/pos_header.dart';
import '../../../pos/presentation/widgets/pos_item_card.dart';
import '../../../pos/presentation/widgets/pos_item_tile.dart';
import '../../../pos/presentation/widgets/pos_sort_choice.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../controllers/sale_order_catalog_controller.dart';
import 'sale_order_cart_page.dart';

enum _SaleOrderCatalogLayout { list, card }

class SaleOrderPage extends ConsumerStatefulWidget {
  const SaleOrderPage({super.key});

  @override
  ConsumerState<SaleOrderPage> createState() => _SaleOrderPageState();
}

class _SaleOrderPageState extends ConsumerState<SaleOrderPage> {
  static const int _pageSize = 12;
  static const double _prefetchExtent = 420;
  static const double _prefetchViewportFraction = 0.7;

  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];
  final List<PosCartEntry> _orderEntries = <PosCartEntry>[];
  _SaleOrderCatalogLayout _catalogLayout = _SaleOrderCatalogLayout.list;
  String _searchTerm = '';
  String _customerId = '';
  String _customerName = '';
  String _warehouse = '';
  String _priceList = '';
  String _referenceCode = '';
  String _note = '';
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    final ItemsState initialState = ref.read(
      saleOrderCatalogControllerProvider,
    );
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    _restoreUiStateFromCatalog(initialState);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveInvalidationBindings();
      unawaited(_loadCatalogWithSaleOrderContext(forceRefresh: true));
    });
  }

  @override
  void dispose() {
    for (final DoctypeLiveRefreshBinding binding in _liveRefreshBindings) {
      binding.dispose();
    }
    _liveRefreshBindings.clear();
    _searchController.dispose();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final ScrollPosition position = _scrollController.position;
    final bool nearBottomByExtent = position.extentAfter <= _prefetchExtent;
    final bool crossedViewportThreshold =
        position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent * _prefetchViewportFraction;
    if (nearBottomByExtent || crossedViewportThreshold) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadCatalogWithSaleOrderContext({
    bool forceRefresh = false,
  }) async {
    final PosCatalogController controller = ref.read(
      saleOrderCatalogControllerProvider.notifier,
    );
    final ItemsState currentState = ref.read(
      saleOrderCatalogControllerProvider,
    );
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    String? priceList = _priceList.trim().isEmpty ? null : _priceList.trim();
    String? warehouse = _warehouse.trim().isEmpty ? null : _warehouse.trim();
    if (username.isNotEmpty && (priceList == null || warehouse == null)) {
      try {
        final dynamic posProfile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
        priceList ??= (posProfile?.priceList as String? ?? '').trim();
        warehouse ??= (posProfile?.warehouse as String? ?? '').trim();
      } catch (_) {
        // Keep generic catalog behavior when POS profile context is unavailable.
      }
    }
    final bool contextChanged = controller.configureCatalogContext(
      priceList: priceList,
      warehouse: warehouse,
    );
    if (mounted &&
        (_priceList != (priceList ?? '') || _warehouse != (warehouse ?? ''))) {
      setState(() {
        _priceList = priceList ?? '';
        _warehouse = warehouse ?? '';
      });
    }
    if (!forceRefresh && currentState.items.isNotEmpty && !contextChanged) {
      _restoreUiStateFromCatalog(currentState);
      _scheduleCatalogPrefetchIfNeeded();
      return;
    }
    await controller.loadInitial();
    if (!mounted) {
      return;
    }
    _restoreUiStateFromCatalog(ref.read(saleOrderCatalogControllerProvider));
    setState(() {
      _visibleCount = _pageSize;
    });
    _scheduleCatalogPrefetchIfNeeded();
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore) {
      return;
    }
    final ItemsState current = ref.read(saleOrderCatalogControllerProvider);
    if (_visibleCount < current.items.length) {
      setState(() => _visibleCount += _pageSize);
      _scheduleCatalogPrefetchIfNeeded();
      return;
    }
    if (!current.hasMore ||
        current.status == ItemsStatus.loading ||
        current.status == ItemsStatus.paginating) {
      return;
    }
    _isLoadingMore = true;
    try {
      final int before = current.items.length;
      await ref
          .read(saleOrderCatalogControllerProvider.notifier)
          .loadNextPage();
      if (!mounted) {
        return;
      }
      final ItemsState refreshed = ref.read(saleOrderCatalogControllerProvider);
      if (refreshed.items.length > before) {
        setState(() => _visibleCount += _pageSize);
      }
      _scheduleCatalogPrefetchIfNeeded();
    } finally {
      _isLoadingMore = false;
    }
  }

  void _scheduleCatalogPrefetchIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || _isLoadingMore) {
        return;
      }
      final ItemsState current = ref.read(saleOrderCatalogControllerProvider);
      if (!current.hasMore ||
          current.status == ItemsStatus.loading ||
          current.status == ItemsStatus.paginating) {
        return;
      }

      final ScrollPosition position = _scrollController.position;
      final bool shortViewport = position.maxScrollExtent <= 0;
      final bool nearBottomByExtent = position.extentAfter <= _prefetchExtent;
      if (shortViewport || nearBottomByExtent) {
        unawaited(_loadMore());
      }
    });
  }

  void _attachLiveInvalidationBindings() {
    if (_liveRefreshBindings.isNotEmpty) {
      return;
    }
    final session = ref.read(authControllerProvider).session;
    const List<String> doctypes = <String>['Item', 'Bin', 'Item Price'];
    for (final String doctype in doctypes) {
      final DoctypeLiveRefreshBinding binding = DoctypeLiveRefreshBinding(
        ref: ref,
        session: session,
        doctype: doctype,
        onRefresh: () async {
          if (!mounted) {
            return;
          }
          await _loadCatalogWithSaleOrderContext(forceRefresh: true);
        },
      );
      _liveRefreshBindings.add(binding);
      unawaited(binding.attach());
    }
  }

  void _restoreUiStateFromCatalog(ItemsState state) {
    final String restoredSearch = (state.query.search ?? '').trim();
    _searchTerm = restoredSearch;
    if (_searchController.text != restoredSearch) {
      _searchController.value = _searchController.value.copyWith(
        text: restoredSearch,
        selection: TextSelection.collapsed(offset: restoredSearch.length),
        composing: TextRange.empty,
      );
    }
  }

  void _applySearch(String value) {
    final String normalized = value.trim();
    final TextSelection selection = TextSelection.collapsed(
      offset: normalized.length,
    );
    _searchController.value = _searchController.value.copyWith(
      text: normalized,
      selection: selection,
      composing: TextRange.empty,
    );
    setState(() {
      _searchTerm = normalized;
      _visibleCount = _pageSize;
    });
    ref
        .read(saleOrderCatalogControllerProvider.notifier)
        .onSearchChanged(normalized);
  }

  void _clearSearch() {
    if (_searchController.text.isEmpty && _searchTerm.isEmpty) {
      ref.read(saleOrderCatalogControllerProvider.notifier).onSearchChanged('');
      return;
    }
    _searchController.value = const TextEditingValue(
      text: '',
      selection: TextSelection.collapsed(offset: 0),
    );
    setState(() {
      _searchTerm = '';
      _visibleCount = _pageSize;
    });
    ref.read(saleOrderCatalogControllerProvider.notifier).onSearchChanged('');
  }

  bool _matchesLocalSearch(ItemEntity item) {
    final String normalized = _searchTerm.trim().toLowerCase();
    final String normalizedKey = _normalizeLooseIdentifier(_searchTerm);
    if (normalized.isEmpty) {
      return true;
    }
    final List<String> candidates = <String>[
      item.id,
      item.itemName,
      item.itemCode ?? '',
      item.barcode ?? '',
      item.description ?? '',
      item.itemGroup,
      item.brand ?? '',
    ];
    for (final String candidate in candidates) {
      final String loweredCandidate = candidate.trim().toLowerCase();
      if (loweredCandidate.contains(normalized)) {
        return true;
      }
      final String normalizedCandidate = _normalizeLooseIdentifier(candidate);
      if (normalizedKey.isNotEmpty &&
          normalizedCandidate.isNotEmpty &&
          normalizedCandidate.contains(normalizedKey)) {
        return true;
      }
    }
    return false;
  }

  String _normalizeLooseIdentifier(String? value) {
    final String normalized = (value ?? '').trim().toLowerCase();
    if (normalized.isEmpty) {
      return '';
    }
    return normalized.replaceAll(RegExp(r'[\s\-_\/]+'), '');
  }

  double _cartQuantityForItem(String itemId) {
    return _orderEntries
        .where((PosCartEntry entry) => entry.item.id == itemId)
        .fold<double>(0, (double sum, PosCartEntry entry) => sum + entry.qty);
  }

  Future<void> _scanBarcodeOrQr() async {
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }
    final String normalized = code.trim();
    final PosCatalogController controller = ref.read(
      saleOrderCatalogControllerProvider.notifier,
    );
    final PosCatalogLookupResult lookup = await controller
        .findBarcodeOrCodeLookup(normalized);
    if (!mounted) {
      return;
    }
    if (lookup.unavailableInSelectedWarehouse) {
      final String label = (lookup.matchedLabel ?? normalized).trim();
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.saleOrderUnavailableCurrentItemCatalogMessage(label),
      );
      _clearSearch();
      return;
    }
    final String matchedItemId = (lookup.itemId ?? '').trim();
    if (matchedItemId.isEmpty) {
      _clearSearch();
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.saleOrderNoItemFoundForCodeMessage(normalized),
      );
      return;
    }

    ItemEntity? matchedItem;
    for (final ItemEntity item
        in ref.read(saleOrderCatalogControllerProvider).items) {
      if (item.id == matchedItemId) {
        matchedItem = item;
        break;
      }
    }
    matchedItem ??= await controller.getItemDetail(matchedItemId);
    if (!mounted) {
      return;
    }
    if (matchedItem == null) {
      context.showAppError(
        AppLocalizations.of(context)!.saleOrderUnableToLoadScannedItemMessage,
      );
      return;
    }
    await _showAddItemSheet(matchedItem);
    if (!mounted) {
      return;
    }
    _clearSearch();
  }

  Future<void> _showAddItemSheet(ItemEntity item) async {
    final PosCartDraft? draft = await showModalBottomSheet<PosCartDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PosAddToCartSheet(item: item),
    );
    if (!mounted || draft == null) {
      return;
    }
    final int existingIndex = _orderEntries.indexWhere(
      (PosCartEntry entry) => entry.matchesDraft(item, draft),
    );

    setState(() {
      if (existingIndex >= 0) {
        final PosCartEntry existing = _orderEntries[existingIndex];
        _orderEntries[existingIndex] = existing.copyWith(
          qty: existing.qty + draft.qty,
        );
      } else {
        _orderEntries.add(PosCartEntry.fromDraft(item, draft));
      }
    });
    context.showAppSuccess(
      AppLocalizations.of(context)!.saleOrderAddedMessage(item.itemName),
    );
  }

  Future<void> _openOrderSheet() async {
    final SaleOrderCartResult? result =
        await Navigator.of(context).push<SaleOrderCartResult>(
          MaterialPageRoute<SaleOrderCartResult>(
            builder: (BuildContext context) => SaleOrderCartPage(
              initialEntries: _orderEntries,
              initialCustomerId: _customerId,
              initialCustomerName: _customerName,
              initialWarehouse: _warehouse,
              initialPriceList: _priceList,
              initialReferenceCode: _referenceCode,
              initialNote: _note,
            ),
          ),
        );
    if (!mounted || result == null) {
      return;
    }
    if (result.createdOnServer) {
      setState(() {
        _orderEntries.clear();
        _customerId = '';
        _customerName = '';
        _referenceCode = '';
        _note = '';
      });
      if (result.submittedOnServer) {
        context.showAppSuccess(
          AppLocalizations.of(context)!.saleOrderSubmittedSuccessfullyMessage(
            result.serverOrderId,
          ),
        );
      } else if (result.submitFailureMessage.trim().isNotEmpty) {
        context.showAppError(
          AppLocalizations.of(context)!.saleOrderCreatedDraftSubmitFailedMessage(
            result.serverOrderId,
            result.submitFailureMessage.trim(),
          ),
        );
      } else {
        context.showAppSuccess(
          AppLocalizations.of(context)!.saleOrderCreatedAsDraftMessage(
            result.serverOrderId,
          ),
        );
      }
      return;
    }
    setState(() {
      _orderEntries
        ..clear()
        ..addAll(result.entries);
      _customerId = result.customerId;
      _customerName = result.customerName;
      _warehouse = result.warehouse;
      _priceList = result.priceList;
      _referenceCode = result.referenceCode;
      _note = result.note;
    });
    unawaited(_loadCatalogWithSaleOrderContext(forceRefresh: true));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ItemsState>(saleOrderCatalogControllerProvider, (
      ItemsState? previous,
      ItemsState next,
    ) {
      final bool itemsChanged =
          previous == null ||
          previous.items.length != next.items.length ||
          previous.status != next.status;
      if (!itemsChanged) {
        return;
      }
      if (next.status == ItemsStatus.success ||
          next.status == ItemsStatus.paginating) {
        _scheduleCatalogPrefetchIfNeeded();
      }
    });

    final ItemsState state = ref.watch(saleOrderCatalogControllerProvider);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String baseUrl =
        ref.watch(authControllerProvider).session?.baseUrl.trim() ?? '';
    final List<ItemEntity> filteredItems = state.items
        .where(_matchesLocalSearch)
        .toList(growable: false);
    final List<ItemEntity> visibleItems = filteredItems
        .take(_visibleCount)
        .toList(growable: false);

    return Column(
      children: <Widget>[
        PosHeader(
          title: l10n.saleOrderTitle,
          cartCount: _orderEntries.length,
          onMenuTap: () => Scaffold.of(context).openDrawer(),
          onCartTap: _openOrderSheet,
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
                  hintText: l10n.saleOrderSearchItemsHint,
                  onChanged: _applySearch,
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<PosSortChoice>(
                tooltip: l10n.sortLabel,
                onSelected: (PosSortChoice value) {
                  setState(() => _visibleCount = _pageSize);
                  ref
                      .read(saleOrderCatalogControllerProvider.notifier)
                      .onSortChanged(
                        field: value.field,
                        ascending: value.ascending,
                      );
                },
                itemBuilder: (BuildContext context) => buildPosSortChoices(l10n)
                    .map(
                      (PosSortChoice choice) => PopupMenuItem<PosSortChoice>(
                        value: choice,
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
                child: SegmentedButton<_SaleOrderCatalogLayout>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    textStyle: WidgetStatePropertyAll<TextStyle?>(
                      Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  segments: <ButtonSegment<_SaleOrderCatalogLayout>>[
                    ButtonSegment<_SaleOrderCatalogLayout>(
                      value: _SaleOrderCatalogLayout.list,
                      icon: const Icon(Icons.list_rounded),
                      label: Text(l10n.listViewLabel),
                    ),
                    ButtonSegment<_SaleOrderCatalogLayout>(
                      value: _SaleOrderCatalogLayout.card,
                      icon: const Icon(Icons.grid_view_rounded),
                      label: Text(l10n.cardViewLabel),
                    ),
                  ],
                  selected: <_SaleOrderCatalogLayout>{_catalogLayout},
                  onSelectionChanged: (Set<_SaleOrderCatalogLayout> values) {
                    setState(() {
                      _catalogLayout = values.first;
                      _visibleCount = _pageSize;
                    });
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
            onAllSelected: () {
              setState(() => _visibleCount = _pageSize);
              ref
                  .read(saleOrderCatalogControllerProvider.notifier)
                  .onFilterChipChanged(showDisabled: false);
            },
            onItemGroupChanged: (String? group) {
              setState(() => _visibleCount = _pageSize);
              ref
                  .read(saleOrderCatalogControllerProvider.notifier)
                  .onFilterChipChanged(itemGroup: group, showDisabled: false);
            },
            onDisabledSelected: () {
              setState(() => _visibleCount = _pageSize);
              ref
                  .read(saleOrderCatalogControllerProvider.notifier)
                  .onFilterChipChanged(showDisabled: true);
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildCatalogView(
            state: state,
            filteredItems: filteredItems,
            visibleItems: visibleItems,
            baseUrl: baseUrl,
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogView({
    required ItemsState state,
    required List<ItemEntity> filteredItems,
    required List<ItemEntity> visibleItems,
    required String baseUrl,
  }) {
    final String searchLabel = _searchTerm.trim();
    final String normalizedQuerySearch = (state.query.search ?? '').trim();
    final bool searchSyncPending =
        searchLabel != normalizedQuerySearch && searchLabel.isNotEmpty;
    final bool searchingRemotely =
        searchLabel.isNotEmpty && state.status == ItemsStatus.loading;
    final bool updatingVisibleItems =
        state.status == ItemsStatus.loading && state.items.isNotEmpty;

    if (state.status == ItemsStatus.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ItemsStatus.error && state.items.isEmpty) {
      final String message =
          state.errorMessage ?? AppLocalizations.of(context)!.saleOrderFailedToLoadItemsMessage;
      return AppLoadErrorReporter(
        message: message,
        actionLabel: AppLocalizations.of(context)!.retryLabel,
        onAction: () => _loadCatalogWithSaleOrderContext(forceRefresh: true),
        child: Center(
          child: AppRetryState(
            title: AppLocalizations.of(context)!.saleOrderUnableToLoadItemsLabel,
            message: message,
            onRetry: () => _loadCatalogWithSaleOrderContext(forceRefresh: true),
          ),
        ),
      );
    }
    if (filteredItems.isEmpty) {
      if (searchSyncPending || searchingRemotely) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CircularProgressIndicator(strokeWidth: 2.4),
            const SizedBox(height: 14),
            Text(
              searchLabel.isEmpty
                  ? AppLocalizations.of(context)!.saleOrderRefreshingItemsLabel
                  : AppLocalizations.of(context)!.searchingSaleOrderItemsFor(
                      searchLabel,
                    ),
            ),
          ],
        );
      }
      return Center(
        child: Text(
          searchLabel.isEmpty
              ? AppLocalizations.of(context)!.saleOrderNoItemsFoundLabel
              : AppLocalizations.of(context)!.noSaleOrderItemsMatched(
                  searchLabel,
                ),
        ),
      );
    }

    Future<void> onRefresh() async {
      setState(() => _visibleCount = _pageSize);
      await _loadCatalogWithSaleOrderContext(forceRefresh: true);
    }

    if (_catalogLayout == _SaleOrderCatalogLayout.list) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          children: <Widget>[
            if (updatingVisibleItems)
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: _SaleOrderCatalogLoadingState(),
              ),
            ...visibleItems.map(
              (ItemEntity item) => PosItemTile(
                item: item,
                baseUrl: baseUrl,
                cartQuantity: _cartQuantityForItem(item.id),
                onAddTap: () => _showAddItemSheet(item),
              ),
            ),
            if (state.status == ItemsStatus.paginating)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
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
        final int itemCount =
            visibleItems.length +
            (state.status == ItemsStatus.paginating ? 1 : 0);

        return RefreshIndicator(
          onRefresh: onRefresh,
          child: CustomScrollView(
            controller: _scrollController,
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                sliver: SliverToBoxAdapter(
                  child: updatingVisibleItems
                      ? const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: _SaleOrderCatalogLoadingState(),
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
                  delegate: SliverChildBuilderDelegate((
                    BuildContext context,
                    int index,
                  ) {
                    if (index >= visibleItems.length) {
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    }
                    final ItemEntity item = visibleItems[index];
                    return PosItemCard(
                      item: item,
                      baseUrl: baseUrl,
                      cartQuantity: _cartQuantityForItem(item.id),
                      onAddTap: () => _showAddItemSheet(item),
                    );
                  }, childCount: itemCount),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SaleOrderCatalogLoadingState extends StatelessWidget {
  const _SaleOrderCatalogLoadingState();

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
              'Updating sale order items...',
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
