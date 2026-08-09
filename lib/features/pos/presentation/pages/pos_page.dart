import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_navigation_config.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../../../../core/realtime/frappe_realtime_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../../items/presentation/pages/item_scan_page.dart';
import '../../../items/presentation/state/items_state.dart';
import '../../../items/presentation/widgets/filter_chip_bar.dart';
import '../../../items/presentation/widgets/search_field.dart';
import '../../../pos_profiles/domain/entities/pos_profile_entity.dart';
import '../../../pos_profiles/presentation/controllers/pos_profiles_controller.dart';
import '../../../sales_invoices/domain/entities/sales_invoice_entity.dart';
import '../../../sales_invoices/presentation/controllers/sales_invoices_controller.dart';
import '../../../../core/widgets/app_retry_state.dart';
import '../../domain/entities/pos_cart_models.dart';
import '../controllers/pos_catalog_controller.dart';
import '../controllers/pos_cart_controller.dart';
import '../controllers/pos_checkout_draft_controller.dart';
import '../controllers/pos_user_info_prompt_controller.dart';
import '../state/pos_page_ui_state.dart';
import '../widgets/pos_add_to_cart_sheet.dart';
import '../widgets/pos_header.dart';
import '../widgets/pos_information_sheet.dart';
import '../widgets/pos_item_card.dart';
import '../widgets/pos_item_tile.dart';
import '../widgets/pos_sort_choice.dart';

enum _PosCatalogLayout { list, card }

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key, this.returnAgainstInvoiceId});

  final String? returnAgainstInvoiceId;

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  static const double _prefetchExtent = 420;
  static const double _prefetchViewportFraction = 0.7;

  late final TextEditingController _searchController;
  late final ScrollController _scrollController;
  final List<DoctypeLiveRefreshBinding> _liveRefreshBindings =
      <DoctypeLiveRefreshBinding>[];
  String _searchTerm = '';
  int _pricingRuleRevision = 0;

  PosPageUiController get _ui => ref.read(posPageUiControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final ItemsState initialState = ref.read(posCatalogControllerProvider);
    _searchController = TextEditingController();
    _scrollController = ScrollController()..addListener(_handleScroll);
    _restoreUiStateFromCatalog(initialState);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachLiveInvalidationBindings();
      unawaited(_bootstrapPage());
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
      _loadMore();
    }
  }

  Future<void> _bootstrapPage() async {
    final String requestedReturnAgainst =
        widget.returnAgainstInvoiceId?.trim() ?? '';
    if (requestedReturnAgainst.isNotEmpty) {
      await _initializeReturnMode(requestedReturnAgainst);
      return;
    }
    await _loadCatalogWithPosContext();
    await _resumeReturnModeIfNeeded();
    await _handleInitialUserInfoPrompt();
  }

  Future<void> _resumeReturnModeIfNeeded() async {
    await ref.read(posCheckoutDraftProvider.notifier).ensureReady();
    await ref.read(posCartControllerProvider.notifier).ensureReady();
    if (!mounted) {
      return;
    }
    final PosCheckoutDraft draft = ref.read(posCheckoutDraftProvider);
    final List<PosCartEntry> entries = ref.read(posCartControllerProvider);
    if (draft.isReturnMode && entries.isNotEmpty) {
      _ui.markInitialPromptHandled();
      _openReturnCartIfNeeded();
    }
  }

  Future<void> _initializeReturnMode(String returnAgainstInvoiceId) async {
    final String normalizedReturnAgainst = returnAgainstInvoiceId.trim();
    if (normalizedReturnAgainst.isEmpty) {
      return;
    }
    final PosCheckoutDraftController draftController = ref.read(
      posCheckoutDraftProvider.notifier,
    );
    final PosCartController cartController = ref.read(
      posCartControllerProvider.notifier,
    );
    await draftController.ensureReady();
    await cartController.ensureReady();
    if (!mounted) {
      return;
    }

    final PosCheckoutDraft currentDraft = ref.read(posCheckoutDraftProvider);
    final List<PosCartEntry> currentEntries = ref.read(
      posCartControllerProvider,
    );
    if (currentDraft.isReturnMode &&
        currentDraft.returnAgainstInvoiceId.trim() == normalizedReturnAgainst &&
        currentEntries.isNotEmpty) {
      _ui.markInitialPromptHandled();
      await _loadCatalogWithPosContext(forceRefresh: true);
      _openReturnCartIfNeeded();
      return;
    }

    SalesInvoiceEntity invoice;
    try {
      invoice = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .getSalesInvoiceDetail(normalizedReturnAgainst);
    } catch (_) {
      if (!mounted) {
        return;
      }
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.posUnableToLoadSalesInvoiceForReturnMessage,
      );
      return;
    }
    if (!mounted) {
      return;
    }
    if (!invoice.canCreateReturn) {
      context.showAppError(
        AppLocalizations.of(
          context,
        )!.posReturnNotAllowedCreditNoteIssuedMessage,
      );
      return;
    }

    final List<PosCartEntry> returnEntries = await _buildReturnCartEntries(
      invoice,
    );
    if (!mounted) {
      return;
    }
    if (returnEntries.isEmpty) {
      context.showAppError(
        AppLocalizations.of(context)!.posNoReturnableItemsMessage,
      );
      return;
    }

    await cartController.replaceEntries(returnEntries, markOpen: false);
    await draftController.beginReturnMode(
      returnAgainstInvoiceId: invoice.id,
      customer: invoice.customer,
      warehouse: invoice.sourceWarehouse,
      priceList: invoice.priceList,
      date: invoice.postingDate == null
          ? PosCheckoutDraft.initial().date
          : _formatServerDate(invoice.postingDate!),
      paymentMode: invoice.paymentMode,
    );
    if (!mounted) {
      return;
    }
    _ui.markInitialPromptHandled();
    await _loadCatalogWithPosContext(forceRefresh: true);
    if (!mounted) {
      return;
    }
    context.showAppSuccess(
      AppLocalizations.of(
        context,
      )!.posReturnLoadedFromInvoiceMessage(invoice.id),
    );
    _openReturnCartIfNeeded();
  }

  Future<List<PosCartEntry>> _buildReturnCartEntries(
    SalesInvoiceEntity invoice,
  ) async {
    final PosCatalogController catalogController = ref.read(
      posCatalogControllerProvider.notifier,
    );
    final List<PosCartEntry> entries = <PosCartEntry>[];
    int index = 0;
    for (final SalesInvoiceLineEntity line in invoice.items) {
      final String itemCode = line.itemCode.trim();
      if (itemCode.isEmpty || line.qty == 0) {
        continue;
      }
      final ItemEntity item = await _resolveReturnItem(catalogController, line);
      entries.add(
        PosCartEntry(
          id: 'return-${invoice.id}-${index++}-${DateTime.now().microsecondsSinceEpoch}',
          item: item,
          uom: line.uom.trim().isEmpty ? item.stockUom : line.uom.trim(),
          conversionFactor: line.conversionFactor <= 0
              ? 1
              : line.conversionFactor,
          batchNo: line.batchNo.trim(),
          serialNo: line.serialNo.trim(),
          expiryDate: line.expiryDate == null
              ? ''
              : _formatServerDate(line.expiryDate!),
          qty: line.qty.abs(),
          price: line.rate ?? item.standardRate ?? item.valuationRate ?? 0,
        ),
      );
    }
    return entries;
  }

  Future<ItemEntity> _resolveReturnItem(
    PosCatalogController controller,
    SalesInvoiceLineEntity line,
  ) async {
    final String itemCode = line.itemCode.trim();
    final String? itemId = await controller.findExactItemIdForBarcodeOrCode(
      itemCode,
    );
    final ItemEntity? detail = itemId == null
        ? null
        : await controller.getItemDetail(itemId);
    if (detail != null) {
      return detail.copyWith(
        hasBatchNo: detail.hasBatchNo || line.batchNo.trim().isNotEmpty,
        hasSerialNo: detail.hasSerialNo || line.serialNo.trim().isNotEmpty,
        hasExpiryDate: detail.hasExpiryDate || line.expiryDate != null,
      );
    }
    final String normalizedUom = line.uom.trim().isEmpty
        ? 'Unit'
        : line.uom.trim();
    return ItemEntity(
      id: itemCode,
      itemCode: itemCode,
      itemName: itemCode,
      itemGroup: '',
      stockUom: normalizedUom,
      description: null,
      stockQty: null,
      openingStock: null,
      disabled: false,
      hasVariants: false,
      maintainStock: true,
      hasBatchNo: line.batchNo.trim().isNotEmpty,
      hasSerialNo: line.serialNo.trim().isNotEmpty,
      hasExpiryDate: line.expiryDate != null,
      valuationRate: line.rate,
      standardRate: line.rate,
      modified: null,
    );
  }

  void _openReturnCartIfNeeded() {
    if (ref.read(posPageUiControllerProvider).returnCartOpened || !mounted) {
      return;
    }
    _ui.markReturnCartOpened();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.push(AppNavigationConfig.posCartRoute);
    });
  }

  String _formatServerDate(DateTime value) {
    final String year = value.year.toString().padLeft(4, '0');
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<void> _loadCatalogWithPosContext({bool forceRefresh = false}) async {
    final PosCatalogController controller = ref.read(
      posCatalogControllerProvider.notifier,
    );
    final ItemsState currentState = ref.read(posCatalogControllerProvider);
    await ref.read(posCheckoutDraftProvider.notifier).ensureReady();
    final PosCheckoutDraft draft = ref.read(posCheckoutDraftProvider);
    final String username =
        ref.read(authControllerProvider).session?.username.trim() ?? '';
    String? priceList;
    String? warehouse;
    if (username.isNotEmpty) {
      try {
        final posProfile = await ref
            .read(posProfilesControllerProvider.notifier)
            .getDefaultPosProfileForUser(username);
        priceList = posProfile?.priceList.trim();
        warehouse = posProfile?.warehouse.trim();
      } catch (_) {
        // Keep generic catalog behavior when POS profile context cannot be loaded.
      }
    }
    priceList = draft.priceList.trim().isNotEmpty
        ? draft.priceList.trim()
        : priceList;
    warehouse = draft.warehouse.trim().isNotEmpty
        ? draft.warehouse.trim()
        : warehouse;
    final bool contextChanged = controller.configureCatalogContext(
      priceList: priceList,
      warehouse: warehouse,
    );
    final bool hasWarmCatalog = currentState.items.isNotEmpty;
    if (!forceRefresh && hasWarmCatalog && !contextChanged) {
      if (!mounted) {
        return;
      }
      _ui.clearCatalogRefreshPending();
      _restoreUiStateFromCatalog(currentState);
      _scheduleCatalogPrefetchIfNeeded();
      return;
    }
    await controller.loadInitial();
    if (!mounted) {
      return;
    }
    _restoreUiStateFromCatalog(ref.read(posCatalogControllerProvider));
    _ui.clearCatalogRefreshPending();
    _scheduleCatalogPrefetchIfNeeded();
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
          _ui.markCatalogRefreshPending();
        },
      );
      _liveRefreshBindings.add(binding);
      unawaited(binding.attach());
    }
  }

  Future<void> _refreshCatalogFromPendingBanner() async {
    _ui.clearCatalogRefreshPending();
    _ui.resetVisibleCount();
    await _loadCatalogWithPosContext(forceRefresh: true);
  }

  bool _hasRequiredCheckoutInfo(PosCheckoutDraft draft) {
    return draft.customer.trim().isNotEmpty &&
        draft.warehouse.trim().isNotEmpty &&
        draft.date.trim().isNotEmpty;
  }

  Future<PosCheckoutDraft?> _showCheckoutInfoSheet(
    PosCheckoutDraft initialDraft, {
    String? title,
    String? submitLabel,
  }) async {
    if (ref.read(posPageUiControllerProvider).showingCheckoutInfoSheet ||
        !mounted) {
      return null;
    }
    _ui.setShowingCheckoutInfoSheet(true);
    try {
      final PosCheckoutDraft?
      updatedDraft = await showModalBottomSheet<PosCheckoutDraft>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (BuildContext context) => PosInformationSheet(
          initialDraft: initialDraft,
          showCampaign: true,
          title: title ?? AppLocalizations.of(context)!.posUserInformationTitle,
          submitLabel:
              submitLabel ??
              AppLocalizations.of(context)!.posSaveInformationLabel,
        ),
      );
      final bool catalogContextChanged =
          updatedDraft != null &&
          (updatedDraft.warehouse.trim() != initialDraft.warehouse.trim() ||
              updatedDraft.priceList.trim() != initialDraft.priceList.trim() ||
              updatedDraft.campaign.trim() != initialDraft.campaign.trim());
      if (catalogContextChanged && mounted) {
        await _loadCatalogWithPosContext(forceRefresh: true);
      }
      return updatedDraft;
    } finally {
      _ui.setShowingCheckoutInfoSheet(false);
    }
  }

  Future<void> _handleInitialUserInfoPrompt() async {
    final PosPageUiState uiState = ref.read(posPageUiControllerProvider);
    if (uiState.initialCheckoutInfoPromptHandled) {
      return;
    }
    _ui.markInitialPromptHandled();
    await ref.read(posCheckoutDraftProvider.notifier).ensureReady();
    if (!mounted) {
      return;
    }
    final PosCheckoutDraft draft = ref.read(posCheckoutDraftProvider);
    final int promptToken = ref.read(posUserInfoPromptTokenProvider);
    final bool hasPendingRetapPrompt =
        promptToken > uiState.lastHandledUserInfoPromptToken;
    if (hasPendingRetapPrompt) {
      _ui.acknowledgeUserInfoPromptToken(promptToken);
    }
    if (!hasPendingRetapPrompt && _hasRequiredCheckoutInfo(draft)) {
      return;
    }
    await _showCheckoutInfoSheet(draft);
  }

  Future<void> _handleUserInfoRetapPrompt(int promptToken) async {
    final int last = ref
        .read(posPageUiControllerProvider)
        .lastHandledUserInfoPromptToken;
    if (promptToken <= last) {
      return;
    }
    _ui.acknowledgeUserInfoPromptToken(promptToken);
    await ref.read(posCheckoutDraftProvider.notifier).ensureReady();
    if (!mounted) {
      return;
    }
    await _showCheckoutInfoSheet(ref.read(posCheckoutDraftProvider));
  }

  Future<bool> _ensureCheckoutInfoBeforeAdding() async {
    await ref.read(posCheckoutDraftProvider.notifier).ensureReady();
    if (!mounted) {
      return false;
    }
    final PosCheckoutDraft initialDraft = ref.read(posCheckoutDraftProvider);
    if (_hasRequiredCheckoutInfo(initialDraft)) {
      return true;
    }
    final PosCheckoutDraft? updatedDraft = await _showCheckoutInfoSheet(
      initialDraft,
    );
    if (!mounted) {
      return false;
    }
    return _hasRequiredCheckoutInfo(
      updatedDraft ?? ref.read(posCheckoutDraftProvider),
    );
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

  Future<void> _loadMore() async {
    final PosPageUiState uiState = ref.read(posPageUiControllerProvider);
    if (uiState.isLoadingMore) {
      return;
    }
    final ItemsState current = ref.read(posCatalogControllerProvider);
    if (uiState.visibleCount < current.items.length) {
      _ui.incrementVisibleCount();
      _scheduleCatalogPrefetchIfNeeded();
      return;
    }
    if (!current.hasMore ||
        current.status == ItemsStatus.loading ||
        current.status == ItemsStatus.paginating) {
      return;
    }
    _ui.setLoadingMore(true);
    try {
      final int before = current.items.length;
      await ref.read(posCatalogControllerProvider.notifier).loadNextPage();
      if (!mounted) {
        return;
      }
      final ItemsState refreshed = ref.read(posCatalogControllerProvider);
      if (refreshed.items.length > before) {
        _ui.incrementVisibleCount();
      }
      _scheduleCatalogPrefetchIfNeeded();
    } finally {
      _ui.setLoadingMore(false);
    }
  }

  void _scheduleCatalogPrefetchIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_scrollController.hasClients ||
          ref.read(posPageUiControllerProvider).isLoadingMore) {
        return;
      }
      final ItemsState current = ref.read(posCatalogControllerProvider);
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

  Future<void> _scanBarcodeOrQr() async {
    final String? code = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const ItemScanPage()),
    );
    if (!mounted || code == null || code.trim().isEmpty) {
      return;
    }
    final String normalized = code.trim();
    final PosCatalogController controller = ref.read(
      posCatalogControllerProvider.notifier,
    );
    final PosCatalogLookupResult lookup = await controller
        .findBarcodeOrCodeLookup(normalized);
    if (!mounted) {
      return;
    }
    if (lookup.unavailableInSelectedWarehouse) {
      final String label = (lookup.matchedLabel ?? normalized).trim();
      final String warehouse = (lookup.selectedWarehouse ?? '').trim();
      final String message = warehouse.isEmpty
          ? AppLocalizations.of(
              context,
            )!.posUnavailableSelectedWarehouseMessage(label)
          : AppLocalizations.of(
              context,
            )!.posUnavailableWarehouseNamedMessage(label, warehouse);
      _clearSearch();
      context.showAppError(message);
      return;
    }
    final String matchedItemId = (lookup.itemId ?? '').trim();
    if (matchedItemId.isEmpty) {
      _clearSearch();
      context.showAppError(
        AppLocalizations.of(context)!.posNoItemFoundForCodeMessage(normalized),
      );
      return;
    }

    ItemEntity? matchedItem;
    for (final ItemEntity item
        in ref.read(posCatalogControllerProvider).items) {
      if (item.id == matchedItemId) {
        matchedItem = item;
        break;
      }
    }
    if (matchedItem == null) {
      matchedItem = await controller.getItemDetail(matchedItemId);
      if (matchedItem == null) {
        if (mounted) {
          _clearSearch();
          context.showAppError(
            AppLocalizations.of(context)!.posUnableToLoadScannedItemMessage,
          );
        }
        return;
      }
    }
    if (!mounted) {
      return;
    }
    await _showAddToCartSheet(matchedItem);
    if (!mounted) {
      return;
    }
    _clearSearch();
  }

  void _applySearch(String value) {
    final String normalized = value.trim();
    _searchController.value = _searchController.value.copyWith(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
      composing: TextRange.empty,
    );
    setState(() => _searchTerm = normalized);
    _ui.resetVisibleCount();
    ref.read(posCatalogControllerProvider.notifier).onSearchChanged(normalized);
  }

  void _clearSearch() {
    if (_searchController.text.isEmpty && _searchTerm.isEmpty) {
      ref.read(posCatalogControllerProvider.notifier).onSearchChanged('');
      return;
    }
    _searchController.value = const TextEditingValue(
      text: '',
      selection: TextSelection.collapsed(offset: 0),
    );
    setState(() => _searchTerm = '');
    _ui.resetVisibleCount();
    ref.read(posCatalogControllerProvider.notifier).onSearchChanged('');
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

  Future<void> _showAddToCartSheet(ItemEntity item) async {
    final PosCheckoutDraft draftState = ref.read(posCheckoutDraftProvider);
    if (draftState.isReturnMode) {
      context.showAppError(
        AppLocalizations.of(context)!.posReturnModeOnlyAllowsItemsMessage,
      );
      return;
    }
    final bool hasCheckoutInfo = await _ensureCheckoutInfoBeforeAdding();
    if (!mounted || !hasCheckoutInfo) {
      return;
    }
    final PosCartDraft? draft = await showModalBottomSheet<PosCartDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (BuildContext context) => PosAddToCartSheet(item: item),
    );
    if (!mounted || draft == null) {
      return;
    }
    await ref
        .read(posCartControllerProvider.notifier)
        .addFromDraft(item, draft);
    await _applyPricingRuleToCart();
  }

  Future<void> _applyPricingRuleToCart() async {
    final int revision = ++_pricingRuleRevision;
    final PosCheckoutDraft checkoutDraft = ref.read(posCheckoutDraftProvider);
    final String customer = checkoutDraft.customer.trim();
    final String priceList = checkoutDraft.priceList.trim();
    if (customer.isEmpty || priceList.isEmpty) return;

    final List<PosCartEntry> entries = ref.read(posCartControllerProvider);
    if (entries.isEmpty) return;
    final String requestSignature = _pricingRuleRequestSignature(
      checkoutDraft,
      entries,
    );

    try {
      final List<PosProfileEntity> profiles = ref
          .read(posProfilesControllerProvider)
          .posProfiles;
      final String company =
          profiles
              .cast<PosProfileEntity?>()
              .firstWhere(
                (PosProfileEntity? p) =>
                    p != null &&
                    p.warehouse.trim() == checkoutDraft.warehouse.trim(),
                orElse: () => profiles.cast<PosProfileEntity?>().firstOrNull,
              )
              ?.company
              .trim() ??
          '';

      final List<PosCartEntry> repriced = await ref
          .read(salesInvoicesControllerProvider.notifier)
          .repriceByCatalogPricingRule(
            customer: customer,
            priceList: priceList,
            campaign: checkoutDraft.campaign.trim(),
            company: company,
            postingDate: checkoutDraft.date.trim(),
            entries: entries,
          );
      if (!mounted || revision != _pricingRuleRevision) return;
      final PosCheckoutDraft currentDraft = ref.read(posCheckoutDraftProvider);
      final List<PosCartEntry> currentEntries = ref.read(
        posCartControllerProvider,
      );
      if (_pricingRuleRequestSignature(currentDraft, currentEntries) !=
          requestSignature) {
        return;
      }

      await ref
          .read(posCartControllerProvider.notifier)
          .replaceEntries(repriced);
    } catch (e) {
      debugPrint('[PricingRule] addToCart reprice error: $e');
    }
  }

  String _pricingRuleRequestSignature(
    PosCheckoutDraft draft,
    List<PosCartEntry> entries,
  ) {
    return jsonEncode(<String, Object?>{
      'customer': draft.customer.trim(),
      'warehouse': draft.warehouse.trim(),
      'price_list': draft.priceList.trim(),
      'campaign': draft.campaign.trim(),
      'posting_date': draft.date.trim(),
      'entries': entries
          .map(
            (PosCartEntry entry) => <String, Object?>{
              'id': entry.id,
              'item_code': entry.item.id.trim(),
              'item_group': entry.item.itemGroup.trim(),
              'uom': entry.uom.trim(),
              'conversion_factor': entry.conversionFactor,
              'qty': entry.qty,
              'price': entry.price,
              'original_price': entry.originalPrice,
              'discount_percentage': entry.discountPercentage,
            },
          )
          .toList(growable: false),
    });
  }

  double _cartQuantityForItem(List<PosCartEntry> cartEntries, String itemId) {
    return cartEntries
        .where((PosCartEntry entry) => entry.item.id == itemId)
        .fold<double>(0, (double sum, PosCartEntry entry) => sum + entry.qty);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(posUserInfoPromptTokenProvider, (int? previous, int next) {
      unawaited(_handleUserInfoRetapPrompt(next));
    });

    ref.listen<ItemsState>(posCatalogControllerProvider, (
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

    final PosPageUiState ui = ref.watch(posPageUiControllerProvider);
    final ItemsState state = ref.watch(posCatalogControllerProvider);
    final List<PosCartEntry> cartEntries = ref.watch(posCartControllerProvider);
    final PosCheckoutDraft checkoutDraft = ref.watch(posCheckoutDraftProvider);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final session = ref.watch(authControllerProvider).session;
    final String baseUrl = session?.baseUrl.trim() ?? '';
    final List<ItemEntity> filteredItems = state.items
        .where(_matchesLocalSearch)
        .toList(growable: false);
    final List<ItemEntity> visibleItems = filteredItems
        .take(ui.visibleCount)
        .toList(growable: false);

    return Column(
      children: <Widget>[
        PosHeader(
          title: l10n.salesLabel,
          cartCount: cartEntries.length,
          onMenuTap: () => Scaffold.of(context).openDrawer(),
          onCartTap: () => context.push('/pos/cart'),
        ),
        if (checkoutDraft.isReturnMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.secondaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.posReturnModeLabel,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.salesInvoiceLabel}: ${checkoutDraft.returnAgainstInvoiceId}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () =>
                          context.push(AppNavigationConfig.posCartRoute),
                      child: Text(l10n.posOpenReturnCartLabel),
                    ),
                  ),
                ],
              ),
            ),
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
                  hintText: l10n.posSearchItemsHint,
                  onChanged: _applySearch,
                ),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<PosSortChoice>(
                tooltip: l10n.sortLabel,
                onSelected: (PosSortChoice value) {
                  _ui.resetVisibleCount();
                  ref
                      .read(posCatalogControllerProvider.notifier)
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
                child: SegmentedButton<_PosCatalogLayout>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    textStyle: WidgetStatePropertyAll<TextStyle?>(
                      Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  segments: <ButtonSegment<_PosCatalogLayout>>[
                    ButtonSegment<_PosCatalogLayout>(
                      value: _PosCatalogLayout.list,
                      icon: const Icon(Icons.list_rounded),
                      label: Text(l10n.listViewLabel),
                    ),
                    ButtonSegment<_PosCatalogLayout>(
                      value: _PosCatalogLayout.card,
                      icon: const Icon(Icons.grid_view_rounded),
                      label: Text(l10n.cardViewLabel),
                    ),
                  ],
                  selected: <_PosCatalogLayout>{
                    ui.isListLayout
                        ? _PosCatalogLayout.list
                        : _PosCatalogLayout.card,
                  },
                  onSelectionChanged: (Set<_PosCatalogLayout> values) {
                    if (values.first == _PosCatalogLayout.list) {
                      _ui.setListLayout();
                    } else {
                      _ui.setCardLayout();
                    }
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
              _ui.resetVisibleCount();
              ref
                  .read(posCatalogControllerProvider.notifier)
                  .onFilterChipChanged(showDisabled: false);
            },
            onItemGroupChanged: (String? group) {
              _ui.resetVisibleCount();
              ref
                  .read(posCatalogControllerProvider.notifier)
                  .onFilterChipChanged(itemGroup: group, showDisabled: false);
            },
            onDisabledSelected: () {
              _ui.resetVisibleCount();
              ref
                  .read(posCatalogControllerProvider.notifier)
                  .onFilterChipChanged(showDisabled: true);
            },
          ),
        ),
        if (ui.catalogRefreshPending)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: _PosCatalogRefreshBanner(
              onRefreshTap: _refreshCatalogFromPendingBanner,
              onDismissTap: _ui.clearCatalogRefreshPending,
            ),
          ),
        const SizedBox(height: 10),
        Expanded(
          child: _buildCatalogView(
            state,
            filteredItems,
            visibleItems,
            baseUrl,
            cartEntries,
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogView(
    ItemsState state,
    List<ItemEntity> filteredItems,
    List<ItemEntity> visibleItems,
    String baseUrl,
    List<PosCartEntry> cartEntries,
  ) {
    final String normalizedSearch = _searchTerm.trim();
    final String normalizedQuerySearch = (state.query.search ?? '').trim();
    final bool searchSyncPending =
        normalizedSearch != normalizedQuerySearch &&
        normalizedSearch.isNotEmpty;
    final bool searchingRemotely =
        normalizedSearch.isNotEmpty && state.status == ItemsStatus.loading;
    final bool updatingVisibleItems =
        state.status == ItemsStatus.loading && state.items.isNotEmpty;

    if (state.status == ItemsStatus.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ItemsStatus.error && state.items.isEmpty) {
      final String message =
          state.errorMessage ??
          AppLocalizations.of(context)!.posFailedToLoadItemsMessage;
      return AppLoadErrorReporter(
        message: message,
        actionLabel: AppLocalizations.of(context)!.retryLabel,
        onAction: _loadCatalogWithPosContext,
        child: Center(
          child: AppRetryState(
            title: AppLocalizations.of(context)!.posUnableToLoadItemsLabel,
            message: message,
            onRetry: _loadCatalogWithPosContext,
          ),
        ),
      );
    }
    if (filteredItems.isEmpty) {
      final String searchLabel = _searchTerm.trim();
      if (searchSyncPending || searchingRemotely) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const CircularProgressIndicator(strokeWidth: 2.4),
            const SizedBox(height: 14),
            Text(
              searchLabel.isEmpty
                  ? AppLocalizations.of(context)!.posRefreshingItemsLabel
                  : AppLocalizations.of(
                      context,
                    )!.searchingPosItemsFor(searchLabel),
            ),
          ],
        );
      }
      return Center(
        child: Text(
          searchLabel.isEmpty
              ? AppLocalizations.of(context)!.posNoItemsFoundLabel
              : AppLocalizations.of(context)!.noPosItemsMatched(searchLabel),
        ),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final PosPageUiState uiSnap = ref.read(posPageUiControllerProvider);
        Future<void> onRefresh() async {
          _ui.resetVisibleCount();
          await _loadCatalogWithPosContext(forceRefresh: true);
        }

        if (uiSnap.isListLayout) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              children: <Widget>[
                if (updatingVisibleItems)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _PosCatalogLoadingState(),
                  ),
                ...visibleItems.map(
                  (ItemEntity item) => RepaintBoundary(
                    child: PosItemTile(
                      item: item,
                      baseUrl: baseUrl,
                      cartQuantity: _cartQuantityForItem(cartEntries, item.id),
                      onAddTap: () => _showAddToCartSheet(item),
                    ),
                  ),
                ),
                if (state.status == ItemsStatus.paginating)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          );
        }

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
                          child: _PosCatalogLoadingState(),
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
                    return RepaintBoundary(
                      child: PosItemCard(
                        item: item,
                        baseUrl: baseUrl,
                        cartQuantity: _cartQuantityForItem(
                          cartEntries,
                          item.id,
                        ),
                        onAddTap: () => _showAddToCartSheet(item),
                      ),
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

class _PosCatalogLoadingState extends StatelessWidget {
  const _PosCatalogLoadingState();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context)!;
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
              l10n.posUpdatingItemsLabel,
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

class _PosCatalogRefreshBanner extends StatelessWidget {
  const _PosCatalogRefreshBanner({
    required this.onRefreshTap,
    required this.onDismissTap,
  });

  final Future<void> Function() onRefreshTap;
  final VoidCallback onDismissTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: <Widget>[
          Icon(Icons.sync_rounded, color: colors.onPrimaryContainer, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.posItemsUpdatedTapToRefreshLabel,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: onRefreshTap, child: Text(l10n.refreshLabel)),
          IconButton(
            onPressed: onDismissTap,
            tooltip: l10n.dismissLabel,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}
