import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/datasources/pop_local_ds.dart';
import '../../domain/entities/pop_models.dart';
import 'pop_checkout_draft_controller.dart';

final popCartControllerProvider =
    StateNotifierProvider<PopCartController, List<PopCartEntry>>((Ref ref) {
      return PopCartController(
        localDataSource: ref.watch(popLocalDataSourceProvider),
        checkoutDraftController: ref.watch(popCheckoutDraftProvider.notifier),
        userKey:
            ref.watch(authControllerProvider).session?.username.trim() ?? '',
      );
    });

class PopCartController extends StateNotifier<List<PopCartEntry>> {
  PopCartController({
    required PopLocalDataSource localDataSource,
    required PopCheckoutDraftController checkoutDraftController,
    required String userKey,
  }) : _localDataSource = localDataSource,
       _checkoutDraftController = checkoutDraftController,
       _userKey = userKey.trim(),
       super(const <PopCartEntry>[]) {
    _hydrateFuture = _hydrate();
  }

  final PopLocalDataSource _localDataSource;
  final PopCheckoutDraftController _checkoutDraftController;
  final String _userKey;
  Future<void>? _hydrateFuture;

  Future<void> _hydrate() async {
    if (_userKey.isEmpty) {
      return;
    }
    final List<PopCartEntry> persisted = await _localDataSource
        .loadOpenCartEntries(userKey: _userKey);
    if (mounted) {
      state = List<PopCartEntry>.unmodifiable(persisted);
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

  Future<void> addFromDraft(PopCatalogItem item, PopCartDraft draft) async {
    await _ensureHydrated();
    await _checkoutDraftController.markOpen();
    final int existingIndex = state.indexWhere(
      (PopCartEntry entry) => entry.matchesDraft(item, draft),
    );
    if (existingIndex >= 0) {
      final List<PopCartEntry> next = List<PopCartEntry>.from(state);
      final PopCartEntry existing = next[existingIndex];
      final PopCartEntry updated = existing.copyWith(qty: existing.qty + draft.qty);
      next[existingIndex] = updated;
      state = List<PopCartEntry>.unmodifiable(next);
      await _persistEntry(updated);
      return;
    }

    final PopCartEntry entry = PopCartEntry.fromDraft(item, draft);
    state = List<PopCartEntry>.unmodifiable(<PopCartEntry>[...state, entry]);
    await _persistEntry(entry);
  }

  Future<void> changeQty(String entryId, double delta) async {
    await _ensureHydrated();
    await _checkoutDraftController.markOpen();
    final int index = state.indexWhere((PopCartEntry entry) => entry.id == entryId);
    if (index < 0) {
      return;
    }
    final List<PopCartEntry> next = List<PopCartEntry>.from(state);
    final PopCartEntry current = next[index];
    final double nextQty = current.qty + delta;
    if (nextQty <= 0) {
      next.removeAt(index);
      state = List<PopCartEntry>.unmodifiable(next);
      await _deleteEntry(entryId);
      return;
    }
    final PopCartEntry updated = current.copyWith(qty: nextQty);
    next[index] = updated;
    state = List<PopCartEntry>.unmodifiable(next);
    await _persistEntry(updated);
  }

  Future<void> replaceEntries(List<PopCartEntry> entries) async {
    await _ensureHydrated();
    await _checkoutDraftController.markOpen();
    final List<PopCartEntry> previous = state;
    state = List<PopCartEntry>.unmodifiable(entries);

    if (_userKey.isEmpty) {
      return;
    }

    final Set<String> nextIds = entries
        .map((PopCartEntry entry) => entry.id.trim())
        .where((String value) => value.isNotEmpty)
        .toSet();
    for (final PopCartEntry existing in previous) {
      if (!nextIds.contains(existing.id.trim())) {
        await _deleteEntry(existing.id);
      }
    }
    for (final PopCartEntry entry in entries) {
      await _persistEntry(entry);
    }
  }

  Future<void> clear() async {
    await _ensureHydrated();
    state = const <PopCartEntry>[];
    if (_userKey.isEmpty) {
      return;
    }
    await _localDataSource.clearOpenCart(userKey: _userKey);
  }

  Future<void> removeEntry(String entryId) async {
    final List<PopCartEntry> next = state
        .where((PopCartEntry entry) => entry.id != entryId)
        .toList(growable: false);
    if (next.length == state.length) {
      return;
    }
    state = List<PopCartEntry>.unmodifiable(next);
    await _checkoutDraftController.markOpen();
    await _deleteEntry(entryId);
  }

  Future<void> _persistEntry(PopCartEntry entry) async {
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
