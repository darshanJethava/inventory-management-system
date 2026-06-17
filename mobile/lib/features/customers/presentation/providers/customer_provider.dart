import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/customer.dart';
import '../../data/customer_repository.dart';

class CustomersState {
  final List<Customer> customers;
  final bool isLoading;
  final String? error;
  final String? search;

  const CustomersState({
    this.customers = const [],
    this.isLoading = false,
    this.error,
    this.search,
  });

  CustomersState copyWith({
    List<Customer>? customers,
    bool? isLoading,
    String? error,
    String? search,
  }) =>
      CustomersState(
        customers: customers ?? this.customers,
        isLoading: isLoading ?? this.isLoading,
        error: error,
        search: search ?? this.search,
      );
}

class CustomersNotifier extends StateNotifier<CustomersState> {
  final CustomerRepository _repo;
  CustomersNotifier(this._repo) : super(const CustomersState(isLoading: true)) {
    fetchCustomers();
  }

  Future<void> fetchCustomers({String? search}) async {
    state = state.copyWith(isLoading: true, error: null, search: search);
    try {
      final customers = await _repo.getCustomers(search: search);
      state = state.copyWith(customers: customers, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }
}

final customersProvider = StateNotifierProvider<CustomersNotifier, CustomersState>((ref) {
  final repo = ref.watch(customerRepositoryProvider);
  return CustomersNotifier(repo);
});

final customerDetailProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) {
  return ref.watch(customerRepositoryProvider).getCustomerDetail(id);
});
