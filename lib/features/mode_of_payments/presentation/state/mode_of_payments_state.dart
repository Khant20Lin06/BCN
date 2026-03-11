import '../../domain/entities/mode_of_payment_entity.dart';

enum ModeOfPaymentsStatus { idle, loading, success, empty, error }

class ModeOfPaymentsState {
  const ModeOfPaymentsState({
    required this.status,
    required this.modeOfPayments,
    required this.searchQuery,
    required this.types,
    this.selectedType,
    this.errorMessage,
  });

  const ModeOfPaymentsState.initial()
    : this(
        status: ModeOfPaymentsStatus.idle,
        modeOfPayments: const <ModeOfPaymentEntity>[],
        searchQuery: '',
        types: const <String>[],
      );

  static const Object _unset = Object();

  final ModeOfPaymentsStatus status;
  final List<ModeOfPaymentEntity> modeOfPayments;
  final String searchQuery;
  final List<String> types;
  final String? selectedType;
  final String? errorMessage;

  bool get hasActiveFilters {
    return searchQuery.trim().isNotEmpty || selectedType != null;
  }

  ModeOfPaymentsState copyWith({
    ModeOfPaymentsStatus? status,
    List<ModeOfPaymentEntity>? modeOfPayments,
    String? searchQuery,
    List<String>? types,
    Object? selectedType = _unset,
    Object? errorMessage = _unset,
  }) {
    return ModeOfPaymentsState(
      status: status ?? this.status,
      modeOfPayments: modeOfPayments ?? this.modeOfPayments,
      searchQuery: searchQuery ?? this.searchQuery,
      types: types ?? this.types,
      selectedType: selectedType == _unset
          ? this.selectedType
          : selectedType as String?,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}
