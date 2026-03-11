import '../../domain/entities/brand_entity.dart';

enum BrandsStatus { idle, loading, success, empty, error }

class BrandsState {
  const BrandsState({
    required this.status,
    required this.brands,
    required this.searchQuery,
    this.errorMessage,
  });

  const BrandsState.initial()
    : this(
        status: BrandsStatus.idle,
        brands: const <BrandEntity>[],
        searchQuery: '',
      );

  static const Object _unset = Object();

  final BrandsStatus status;
  final List<BrandEntity> brands;
  final String searchQuery;
  final String? errorMessage;

  bool get hasActiveFilters => searchQuery.trim().isNotEmpty;

  BrandsState copyWith({
    BrandsStatus? status,
    List<BrandEntity>? brands,
    String? searchQuery,
    Object? errorMessage = _unset,
  }) {
    return BrandsState(
      status: status ?? this.status,
      brands: brands ?? this.brands,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
