import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../storage/token_storage.dart';
import '../../features/authentication/data/auth_repository.dart';
import '../../features/products/data/product_repository.dart';
import '../../features/inventory/data/inventory_repository.dart';
import '../../features/sales/data/sales_repository.dart';
import '../../features/workers/data/worker_repository.dart';
import '../../features/customers/data/customer_repository.dart';

import '../../features/authentication/presentation/session_notifier.dart';

final tokenStorageProvider = Provider<TokenStorage>((_) => TokenStorage());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onUnauthenticated: () {
      ref.read(sessionNotifierProvider.notifier).logout();
    },
  );
});

// ── Authenticated Dio (Bearer token + retry, 30s/45s timeouts) ───────────────
final dioProvider = Provider<Dio>((ref) {
  return ref.watch(apiClientProvider).authenticatedDio;
});

final authDioProvider = Provider<Dio>((ref) {
  return ref.watch(apiClientProvider).authenticatedDio;
});

// ── AuthRepository uses loginDio — public (no Bearer) with 30s/45s timeout ──
// This is critical: login, register, and token refresh hit MongoDB on a cold
// start (Atlas can take 5-12s), so they need more than 10s.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dio: ref.watch(apiClientProvider).loginDio,
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(
    dio: ref.watch(authDioProvider),
  );
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(
    dio: ref.watch(authDioProvider),
  );
});

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepository(
    dio: ref.watch(authDioProvider),
  );
});

final workerRepositoryProvider = Provider<WorkerRepository>((ref) {
  return WorkerRepository(
    dio: ref.watch(authDioProvider),
  );
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository(
    dio: ref.watch(authDioProvider),
  );
});
