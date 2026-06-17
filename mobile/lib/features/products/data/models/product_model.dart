import '../../domain/entities/product.dart';
import '../../../../core/utils/json_parsers.dart';

class ProductModel extends Product {
  const ProductModel({
    required super.id,
    required super.name,
    required super.color,
    super.barcode,
    required super.category,
    super.description,
    required super.costPrice,
    required super.sellingPrice,
    required super.quantity,
    super.image,
    required super.lowStockAlert,
    super.isActive = true,
    super.createdAt,
    super.updatedAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['_id'] ?? json['id'];
    return ProductModel(
      id: rawId is Map ? rawId['\$oid'] as String : parseString(rawId) ?? '',
      name: parseString(json['name']) ?? '',
      color: parseString(json['color']) ?? 'Black',
      barcode: json['barcode'] as String?,
      category: parseString(json['category']) ?? '',
      description: json['description'] as String?,
      costPrice: parseDouble(json['costPrice']),
      sellingPrice: parseDouble(json['sellingPrice']),
      quantity: parseInt(json['quantity']),
      image: (json['image'] ?? json['imageUrl']) as String?,
      lowStockAlert: parseInt(json['lowStockAlert'], defaultValue: 5),
      isActive: json['isActive'] as bool? ?? true,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'] as String) : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'color': color,
      if (barcode != null && barcode!.isNotEmpty) 'barcode': barcode,
      'category': category,
      if (description != null && description!.isNotEmpty) 'description': description,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'quantity': quantity,
      if (image != null && image!.isNotEmpty) 'image': image,
      'lowStockAlert': lowStockAlert,
      'isActive': isActive,
    };
  }
}
