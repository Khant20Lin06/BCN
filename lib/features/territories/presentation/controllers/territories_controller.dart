import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/frappe_error_message.dart';
import '../../data/datasources/territory_remote_ds.dart';
import '../../domain/entities/territory_entity.dart';
import '../state/territories_state.dart';

final territoriesControllerProvider =
    StateNotifierProvider<TerritoriesController, TerritoriesState>((Ref ref) {
      return TerritoriesController(ref.watch(territoryRemoteDataSourceProvider));
    });

final territoryDetailProvider = FutureProvider.family<TerritoryEntity, String>((
  Ref ref,
  String id,
) async {
  return ref
      .watch(territoriesControllerProvider.notifier)
      .getTerritoryDetail(id);
});

class TerritoriesController extends StateNotifier<TerritoriesState> {
  TerritoriesController(this._remoteDataSource)
    : super(const TerritoriesState.initial());

  final TerritoryRemoteDataSource _remoteDataSource;
  Timer? _searchDebounce;

  Future<void> loadTerritories({bool resetSearch = true}) async {
    if (resetSearch) {
      _searchDebounce?.cancel();
      state = state.copyWith(searchQuery: '');
    }
    state = state.copyWith(
      status: TerritoriesStatus.loading,
      errorMessage: null,
    );

    try {
      final String search = state.searchQuery.trim();
      final List<TerritoryEntity> territories = await _remoteDataSource
          .fetchTerritories(search: search);

      state = state.copyWith(
        status: territories.isEmpty
            ? TerritoriesStatus.empty
            : TerritoriesStatus.success,
        territories: territories,
      );
    } catch (error) {
      state = state.copyWith(
        status: TerritoriesStatus.error,
        errorMessage: _toFailure(error).message,
      );
    }
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      state = state.copyWith(searchQuery: value.trim());
      unawaited(loadTerritories(resetSearch: false));
    });
  }

  Future<TerritoryEntity> getTerritoryDetail(String id) async {
    return _remoteDataSource.fetchTerritoryDetail(id);
  }

  Future<List<String>> fetchParentTerritories() async {
    return _remoteDataSource.fetchParentTerritories();
  }

  Future<Failure?> createTerritory({
    required String territoryName,
    String? parentTerritory,
    required bool isGroup,
  }) async {
    try {
      await _remoteDataSource.createTerritory(
        territoryName: territoryName,
        parentTerritory: parentTerritory,
        isGroup: isGroup,
      );
      await loadTerritories(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> updateTerritory({
    required String id,
    required String territoryName,
    String? parentTerritory,
    required bool isGroup,
  }) async {
    try {
      await _remoteDataSource.updateTerritory(
        id: id,
        territoryName: territoryName,
        parentTerritory: parentTerritory,
        isGroup: isGroup,
      );
      await loadTerritories(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Future<Failure?> deleteTerritory(String id) async {
    try {
      await _remoteDataSource.deleteTerritory(id);
      await loadTerritories(resetSearch: false);
      return null;
    } catch (error) {
      return _toFailure(error);
    }
  }

  Failure _toFailure(Object error) {
    return toUserVisibleFailure(error);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }
}
