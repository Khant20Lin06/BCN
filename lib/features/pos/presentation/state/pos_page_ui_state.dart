import 'package:flutter_riverpod/flutter_riverpod.dart';

/// UI-only state for PosPage: layout choice, scroll pagination, and
/// one-time prompt guards.  Separated from business state so PosPage
/// itself stays a thin widget with no `setState` for these fields.
class PosPageUiState {
  const PosPageUiState({
    this.isListLayout = true,
    this.visibleCount = _defaultPageSize,
    this.isLoadingMore = false,
    this.catalogRefreshPending = false,
    this.initialCheckoutInfoPromptHandled = false,
    this.showingCheckoutInfoSheet = false,
    this.lastHandledUserInfoPromptToken = 0,
    this.returnCartOpened = false,
  });

  static const int _defaultPageSize = 12;

  final bool isListLayout;
  final int visibleCount;
  final bool isLoadingMore;
  final bool catalogRefreshPending;
  final bool initialCheckoutInfoPromptHandled;
  final bool showingCheckoutInfoSheet;
  final int lastHandledUserInfoPromptToken;
  final bool returnCartOpened;

  PosPageUiState copyWith({
    bool? isListLayout,
    int? visibleCount,
    bool? isLoadingMore,
    bool? catalogRefreshPending,
    bool? initialCheckoutInfoPromptHandled,
    bool? showingCheckoutInfoSheet,
    int? lastHandledUserInfoPromptToken,
    bool? returnCartOpened,
  }) {
    return PosPageUiState(
      isListLayout: isListLayout ?? this.isListLayout,
      visibleCount: visibleCount ?? this.visibleCount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      catalogRefreshPending: catalogRefreshPending ?? this.catalogRefreshPending,
      initialCheckoutInfoPromptHandled:
          initialCheckoutInfoPromptHandled ?? this.initialCheckoutInfoPromptHandled,
      showingCheckoutInfoSheet:
          showingCheckoutInfoSheet ?? this.showingCheckoutInfoSheet,
      lastHandledUserInfoPromptToken:
          lastHandledUserInfoPromptToken ?? this.lastHandledUserInfoPromptToken,
      returnCartOpened: returnCartOpened ?? this.returnCartOpened,
    );
  }

  /// Reset pagination counters when search/filter changes.
  PosPageUiState resetPagination() =>
      copyWith(visibleCount: _defaultPageSize, isLoadingMore: false);
}

class PosPageUiController extends StateNotifier<PosPageUiState> {
  PosPageUiController() : super(const PosPageUiState());

  static const int pageSize = PosPageUiState._defaultPageSize;

  // ── layout ────────────────────────────────────────────────
  void setListLayout() =>
      state = state.copyWith(isListLayout: true).resetPagination();

  void setCardLayout() =>
      state = state.copyWith(isListLayout: false).resetPagination();

  // ── pagination ────────────────────────────────────────────
  void incrementVisibleCount() =>
      state = state.copyWith(visibleCount: state.visibleCount + pageSize);

  void resetVisibleCount() =>
      state = state.copyWith(visibleCount: pageSize);

  void setLoadingMore(bool value) =>
      state = state.copyWith(isLoadingMore: value);

  // ── catalog refresh banner ────────────────────────────────
  void markCatalogRefreshPending() =>
      state = state.copyWith(catalogRefreshPending: true);

  void clearCatalogRefreshPending() =>
      state = state.copyWith(catalogRefreshPending: false);

  // ── checkout info prompt ──────────────────────────────────
  void markInitialPromptHandled() =>
      state = state.copyWith(initialCheckoutInfoPromptHandled: true);

  void setShowingCheckoutInfoSheet(bool value) =>
      state = state.copyWith(showingCheckoutInfoSheet: value);

  void acknowledgeUserInfoPromptToken(int token) =>
      state = state.copyWith(lastHandledUserInfoPromptToken: token);

  // ── return cart ───────────────────────────────────────────
  void markReturnCartOpened() =>
      state = state.copyWith(returnCartOpened: true);
}

final posPageUiControllerProvider =
    StateNotifierProvider.autoDispose<PosPageUiController, PosPageUiState>(
  (_) => PosPageUiController(),
);
