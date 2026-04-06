import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../items/domain/entities/item_entity.dart';
import '../../data/datasources/pos_local_ds.dart';
import '../../domain/entities/pos_cart_models.dart';
import 'pos_checkout_draft_controller.dart';

final posCartControllerProvider =
    StateNotifierProvider<PosCartController, List<PosCartEntry>>(
      (Ref ref) => PosCartController(
        localDataSource: ref.watch(posLocalDataSourceProvider),
        checkoutDraftController: ref.watch(posCheckoutDraftProvider.notifier),
        userKey:
            ref.watch(authControllerProvider).session?.username.trim() ?? '',
      ),
    );

class PosCartController extends StateNotifier<List<PosCartEntry>> {
  PosCartController({
    required PosLocalDataSource localDataSource,
    required PosCheckoutDraftController checkoutDraftController,
    required String userKey,
  }) : _localDataSource = localDataSource,
       _checkoutDraftController = checkoutDraftController,
       _userKey = userKey.trim(),
       super(const <PosCartEntry>[]) {
    _hydrateFuture = _hydrate();
  }

  final PosLocalDataSource _localDataSource;
  final PosCheckoutDraftController _checkoutDraftController;
  final String _userKey;
  Future<void>? _hydrateFuture;

  Future<void> _hydrate() async {
    if (_userKey.isEmpty) {
      return;
    }
    final List<PosCartEntry> persisted = await _localDataSource
        .loadOpenCartEntries(userKey: _userKey);
    if (mounted) {
      state = List<PosCartEntry>.unmodifiable(persisted);
    }
  }

  Future<void> _ensureHydrated() async {
    final Future<void>? hydrateFuture = _hydrateFuture;
    if (hydrateFuture != null) {
      await hydrateFuture;
      _hydrateFuture = null;
    }
  }

  @visibleForTesting
  Future<void> get hydrated => _ensureHydrated();

  Future<void> ensureReady() => _ensureHydrated();

  Future<void> addFromDraft(ItemEntity item, PosCartDraft draft) async {
    await _ensureHydrated();
    await _checkoutDraftController.markOpen();
    final int existingIndex = state.indexWhere(
      (PosCartEntry entry) => entry.matchesDraft(item, draft),
    );
    if (existingIndex >= 0) {
      final List<PosCartEntry> next = List<PosCartEntry>.from(state);
      final PosCartEntry existing = next[existingIndex];
      final PosCartEntry updated = existing.copyWith(
        qty: existing.qty + draft.qty,
        revalidationWarning: null,
        stockWarning: null,
      );
      next[existingIndex] = updated;
      state = List<PosCartEntry>.unmodifiable(next);
      await _persistEntry(updated);
      return;
    }
    final PosCartEntry entry = PosCartEntry.fromDraft(item, draft);
    state = List<PosCartEntry>.unmodifiable(<PosCartEntry>[...state, entry]);
    await _persistEntry(entry);
  }

  Future<void> changeQty(String entryId, double delta) async {
    await _ensureHydrated();
    await _checkoutDraftController.markOpen();
    final int index = state.indexWhere((PosCartEntry entry) => entry.id == entryId);
    if (index < 0) {
      return;
    }
    final List<PosCartEntry> next = List<PosCartEntry>.from(state);
    final PosCartEntry current = next[index];
    final double nextQty = current.qty + delta;
    if (nextQty <= 0) {
      next.removeAt(index);
      state = List<PosCartEntry>.unmodifiable(next);
      await _deleteEntry(entryId);
    } else {
      final PosCartEntry updated = current.copyWith(
        qty: nextQty,
        revalidationWarning: null,
        stockWarning: null,
      );
      next[index] = updated;
      state = List<PosCartEntry>.unmodifiable(next);
      await _persistEntry(updated);
    }
  }

  Future<void> clear() async {
    await _ensureHydrated();
    state = const <PosCartEntry>[];
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.clearOpenCart(userKey: _userKey);
  }

  Future<void> removeEntry(String entryId) async {
    final List<PosCartEntry> next = state
        .where((PosCartEntry entry) => entry.id != entryId)
        .toList(growable: false);
    if (next.length == state.length) {
      return;
    }
    state = List<PosCartEntry>.unmodifiable(next);
    await _checkoutDraftController.markOpen();
    await _deleteEntry(entryId);
  }

  Future<void> replaceEntries(
    List<PosCartEntry> entries, {
    bool markOpen = false,
  }) async {
    await _ensureHydrated();
    if (markOpen) {
      await _checkoutDraftController.markOpen();
    }

    final List<PosCartEntry> previous = state;
    state = List<PosCartEntry>.unmodifiable(entries);

    if (_userKey.isEmpty) {
      return;
    }

    final Set<String> nextIds = entries
        .map((PosCartEntry entry) => entry.id.trim())
        .where((String value) => value.isNotEmpty)
        .toSet();
    for (final PosCartEntry existing in previous) {
      if (!nextIds.contains(existing.id.trim())) {
        await _deleteEntry(existing.id);
      }
    }
    for (final PosCartEntry entry in entries) {
      await _persistEntry(entry);
    }
  }

  Future<void> _persistEntry(PosCartEntry entry) async {
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.upsertOpenCartEntry(userKey: _userKey, entry: entry);
  }

  Future<void> _deleteEntry(String entryId) async {
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.deleteOpenCartEntry(
      userKey: _userKey,
      entryId: entryId,
    );
  }
}
