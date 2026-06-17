import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    required this.id,
    required this.name,
    required this.color,
    this.barcode,
    required this.category,
    this.description,
    required this.costPrice,
    required this.sellingPrice,
    required this.quantity,
    this.image,
    required this.lowStockAlert,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String color;
  final String? barcode;
  final String category;
  final String? description;
  final double costPrice;
  final double sellingPrice;
  final int quantity;
  final String? image;
  final int lowStockAlert;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isLowStock => quantity <= lowStockAlert;
  bool get isOutOfStock => quantity <= 0;

  @override
  List<Object?> get props => [
        id, name, color, barcode, category, description,
      costPrice, sellingPrice, quantity, image,
      lowStockAlert, isActive,
      ];

  Product copyWith({
    String? id,
    String? name,
    String? color,
    String? barcode,
    String? category,
    String? description,
    double? costPrice,
    double? sellingPrice,
    int? quantity,
    String? image,
    int? lowStockAlert,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      description: description ?? this.description,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      quantity: quantity ?? this.quantity,
      image: image ?? this.image,
      lowStockAlert: lowStockAlert ?? this.lowStockAlert,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
