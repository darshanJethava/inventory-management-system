import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/entities/product.dart';
import '../../data/product_repository.dart';
import '../../../dashboard/presentation/providers/dashboard_provider.dart';

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  late final ProductRepository _repository;
  int _currentPage = 1;
  bool _hasMore = true;
  String? _searchQuery;
  String? _categoryFilter;

  bool get hasMore => _hasMore;

  @override
  FutureOr<List<Product>> build() async {
    _repository = ref.watch(productRepositoryProvider);
    return _fetchInitial();
  }

  Future<List<Product>> _fetchInitial() async {
    _currentPage = 1;
    _hasMore = true;
    final res = await _repository.getProducts(
      page: _currentPage,
      limit: 20,
      search: _searchQuery,
      category: _categoryFilter,
    );

    _hasMore = res.pagination.page < res.pagination.totalPages;
    if (_hasMore) _currentPage++;

    return res.products;
  }

  Future<void> fetchProducts({bool refresh = false, String? search, String? category, String? sortBy}) async {
    if (search != null) {
      _searchQuery = search.isEmpty ? null : search;
    }
    if (category != null || search != null) {
      _categoryFilter = category;
    }

    if (refresh) {
      state = const AsyncLoading();
      state = await AsyncValue.guard(() => _fetchInitial());
      return;
    }

    if (!_hasMore || state.isLoading) return;

    state = const AsyncLoading<List<Product>>().copyWithPrevious(state);

    state = await AsyncValue.guard(() async {
      final res = await _repository.getProducts(
        page: _currentPage,
        limit: 20,
        search: _searchQuery,
        category: _categoryFilter,
      );

      _hasMore = res.pagination.page < res.pagination.totalPages;
      if (_hasMore) _currentPage++;

      final previousProducts = state.value ?? [];
      return [...previousProducts, ...res.products];
    });
  }

  /// Adds a product. On error, restores the previous state so the list is NOT wiped.
  Future<void> addProduct(Map<String, dynamic> payload) async {
    // Save previous state so we can restore on error
    final previousState = state;
    state = const AsyncLoading<List<Product>>().copyWithPrevious(state);
    try {
      await _repository.createProduct(payload);
      final newList = await _fetchInitial();
      state = AsyncData(newList);
      ref.read(dashboardProvider.notifier).fetch();
    } catch (e, st) {
      // Restore previous state — don't show AsyncError which wipes the list
      state = previousState;
      rethrow;
    }
  }

  /// Updates a product. On error, restores the previous state.
  Future<void> updateProduct(String id, Map<String, dynamic> payload) async {
    final previousState = state;
    state = const AsyncLoading<List<Product>>().copyWithPrevious(state);
    try {
      final updated = await _repository.updateProduct(id, payload);
      final currentList = state.value ?? previousState.value ?? [];
      state = AsyncData(currentList.map((p) => p.id == id ? updated : p).toList());
    } catch (e, st) {
      state = previousState;
      rethrow;
    }
  }

  /// Deletes a product. On error, restores the previous state.
  Future<void> deleteProduct(String id) async {
    final previousState = state;
    state = const AsyncLoading<List<Product>>().copyWithPrevious(state);
    try {
      await _repository.deleteProduct(id);
      final currentList = state.value ?? previousState.value ?? [];
      state = AsyncData(currentList.where((p) => p.id != id).toList());
    } catch (e, st) {
      state = previousState;
      rethrow;
    }
  }
}

final productsProvider = AsyncNotifierProvider<ProductsNotifier, List<Product>>(ProductsNotifier.new);
