import '../../domain/entities/pos_profile_entity.dart';

enum PosProfilesStatus { idle, loading, success, empty, error }

class PosProfilesState {
  const PosProfilesState({
    required this.status,
    required this.posProfiles,
    required this.searchQuery,
    required this.companies,
    required this.warehouses,
    this.selectedStatus,
    this.selectedCompany,
    this.selectedWarehouse,
    this.errorMessage,
  });

  const PosProfilesState.initial()
    : this(
        status: PosProfilesStatus.idle,
        posProfiles: const <PosProfileEntity>[],
        searchQuery: '',
        companies: const <String>[],
        warehouses: const <String>[],
      );

  static const Object _unset = Object();

  final PosProfilesStatus status;
  final List<PosProfileEntity> posProfiles;
  final String searchQuery;
  final List<String> companies;
  final List<String> warehouses;
  final String? selectedStatus;
  final String? selectedCompany;
  final String? selectedWarehouse;
  final String? errorMessage;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty ||
        selectedStatus != null ||
        selectedCompany != null ||
        selectedWarehouse != null;
  }

  PosProfilesState copyWith({
    PosProfilesStatus? status,
    List<PosProfileEntity>? posProfiles,
    String? searchQuery,
    List<String>? companies,
    List<String>? warehouses,
    Object? selectedStatus = _unset,
    Object? selectedCompany = _unset,
    Object? selectedWarehouse = _unset,
    Object? errorMessage = _unset,
  }) {
    return PosProfilesState(
      status: status ?? this.status,
      posProfiles: posProfiles ?? this.posProfiles,
      searchQuery: searchQuery ?? this.searchQuery,
      companies: companies ?? this.companies,
      warehouses: warehouses ?? this.warehouses,
      selectedStatus: selectedStatus == _unset
          ? this.selectedStatus
          : selectedStatus as String?,
      selectedCompany: selectedCompany == _unset
          ? this.selectedCompany
          : selectedCompany as String?,
      selectedWarehouse: selectedWarehouse == _unset
          ? this.selectedWarehouse
          : selectedWarehouse as String?,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
