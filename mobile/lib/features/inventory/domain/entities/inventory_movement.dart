import 'package:equatable/equatable.dart';

enum MovementType { incoming, outgoing, adjustment }

class InventoryMovement extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final MovementType type;
  final int quantity;
  final String? note;
  final DateTime createdAt;

  const InventoryMovement({
    required this.id,
    required this.productId,
    required this.productName,
    required this.type,
    required this.quantity,
    this.note,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, productId, productName, type, quantity, note, createdAt];
}
