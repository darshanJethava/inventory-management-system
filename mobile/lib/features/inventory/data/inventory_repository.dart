import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../domain/entities/inventory_movement.dart';
import 'models/inventory_movement_model.dart';

class InventoryRepository {
  final Dio _dio;
  InventoryRepository({required Dio dio}) : _dio = dio;

  Future<List<InventoryMovement>> getMovements({String? productId, String? type}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/inventory/movements'),
        queryParameters: {
          if (productId != null) 'productId': productId,
          if (type != null) 'type': type,
        },
      );

      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch movements');
      }

      final List<dynamic> list = data['data']?['movements'] ?? data['data'] ?? [];
      return list.map((json) => InventoryMovementModel.fromJson(json as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> adjustStock({
    required String productId,
    required int quantity,
    required MovementType type,
    String? note,
    String reason = 'other',
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/inventory/adjust'),
        data: {
          'productId': productId,
          'quantity': quantity,
          'type': type.name,
          'reason': reason,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );

      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to adjust stock');
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
