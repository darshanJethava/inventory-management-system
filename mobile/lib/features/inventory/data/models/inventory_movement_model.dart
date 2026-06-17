import '../../domain/entities/inventory_movement.dart';
import '../../../../core/utils/json_parsers.dart';

class InventoryMovementModel extends InventoryMovement {
  const InventoryMovementModel({
    required super.id,
    required super.productId,
    required super.productName,
    required super.type,
    required super.quantity,
    super.note,
    required super.createdAt,
  });

  factory InventoryMovementModel.fromJson(Map<String, dynamic> json) {
    return InventoryMovementModel(
      id: parseString(json['id'] ?? json['_id']) ?? '',
      productId: parseString(json['productId']) ?? '',
      productName: parseString(json['productName']) ?? '',
      type: MovementType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MovementType.adjustment,
      ),
      quantity: parseInt(json['quantity']),
      note: json['note'] as String?,
      createdAt: parseDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'productName': productName,
      'type': type.name,
      'quantity': quantity,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
