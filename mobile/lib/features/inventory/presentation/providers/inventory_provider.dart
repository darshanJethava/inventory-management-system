import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/entities/inventory_movement.dart';
import '../../data/inventory_repository.dart';
import '../../../products/presentation/providers/product_provider.dart';

class InventoryNotifier extends AsyncNotifier<List<InventoryMovement>> {
  @override
  FutureOr<List<InventoryMovement>> build() async {
    return ref.watch(inventoryRepositoryProvider).getMovements();
  }

  Future<void> fetchMovements({bool refresh = false, String? productId}) async {
    if (refresh) {
      state = const AsyncLoading<List<InventoryMovement>>().copyWithPrevious(state);
    }

    state = await AsyncValue.guard(() {
      return ref.read(inventoryRepositoryProvider).getMovements(productId: productId);
    });
  }

  Future<void> adjustStock({
    required String productId,
    required int quantity,
    required MovementType type,
    String? note,
  }) async {
    state = const AsyncLoading<List<InventoryMovement>>().copyWithPrevious(state);
    try {
      final repo = ref.read(inventoryRepositoryProvider);
      await repo.adjustStock(
        productId: productId,
        quantity: quantity,
        type: type,
        note: note,
      );
      
      // Refresh products to show updated stock
      ref.invalidate(productsProvider);
      
      final movements = await repo.getMovements();
      state = AsyncData(movements);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> refresh() async {
    await fetchMovements(refresh: true);
  }
}

final inventoryProvider = AsyncNotifierProvider<InventoryNotifier, List<InventoryMovement>>(InventoryNotifier.new);
