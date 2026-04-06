import '../../domain/entities/customer_entity.dart';

enum CustomersStatus { idle, loading, success, empty, error }

class CustomersState {
  const CustomersState({
    required this.status,
    required this.customers,
    required this.searchQuery,
    required this.hasMore,
    required this.isLoadingMore,
    this.errorMessage,
  });

  const CustomersState.initial()
    : this(
        status: CustomersStatus.idle,
        customers: const <CustomerEntity>[],
        searchQuery: '',
        hasMore: true,
        isLoadingMore: false,
      );

  final CustomersStatus status;
  final List<CustomerEntity> customers;
  final String searchQuery;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  CustomersState copyWith({
    CustomersStatus? status,
    List<CustomerEntity>? customers,
    String? searchQuery,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
  }) {
    return CustomersState(
      status: status ?? this.status,
      customers: customers ?? this.customers,
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
    );
  }
}
