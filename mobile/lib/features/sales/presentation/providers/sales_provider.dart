import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../data/sales_repository.dart';
import '../../domain/entities/sale.dart';
import '../../../products/presentation/providers/product_provider.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';
import '../../../inventory/presentation/providers/inventory_provider.dart';

final salesProvider = StateNotifierProvider<SalesNotifier, AsyncValue<List<Sale>>>((ref) {
  final repository = ref.watch(salesRepositoryProvider);
  return SalesNotifier(repository, ref);
});

class SalesNotifier extends StateNotifier<AsyncValue<List<Sale>>> {
  SalesNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    fetchSales();
  }

  final SalesRepository _repository;
  final Ref _ref;
  final int _pageSize = 20;
  int _currentPage = 1;
  bool _hasMore = true;
  bool _isFetching = false;

  bool get hasMore => _hasMore;

  Future<void> fetchSales({bool refresh = false}) async {
    if (_isFetching) return;
    if (!refresh && !_hasMore) return;

    _isFetching = true;
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }

    state = const AsyncLoading<List<Sale>>().copyWithPrevious(state);

    try {
      final sales = await _repository.getSales(page: _currentPage, limit: _pageSize);
      _hasMore = sales.length == _pageSize;
      if (_hasMore) {
        _currentPage += 1;
      }

      final existing = refresh ? <Sale>[] : (state.value ?? <Sale>[]);
      state = AsyncValue.data([...existing, ...sales]);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    } finally {
      _isFetching = false;
    }
  }

  Future<void> loadMore() async {
    await fetchSales();
  }

  Future<void> refresh() async {
    await fetchSales(refresh: true);
  }

  Future<Sale> processSale({
    required List<Map<String, dynamic>> items,
    double discount = 0,
    double tax = 0,
    String paymentMethod = 'cash',
    Map<String, dynamic>? customer,
  }) async {
    try {
      final payload = {
        'items': items,
        'discount': discount,
        'tax': tax,
        'paymentMethod': paymentMethod,
        if (customer != null && (customer['name'] as String?)?.isNotEmpty == true)
          'customer': customer,
      };

      final newSale = await _repository.createSale(payload);

      // Update local state if successful
      if (state.hasValue) {
        state = AsyncValue.data([newSale, ...state.value!]);
      }

      // We must refresh the product list to show updated stock
      _ref.read(productsProvider.notifier).fetchProducts(refresh: true);
      _ref.read(dashboardProvider.notifier).fetch();
      _ref.read(inventoryProvider.notifier).refresh();

      return newSale;
    } catch (e) {
      rethrow;
    }
  }
}
