import 'package:equatable/equatable.dart';
import '../../../core/utils/json_parsers.dart';

class Customer extends Equatable {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    required this.totalSpent,
    required this.totalPurchases,
    this.lastPurchaseAt,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? phone;
  final String? address;
  final double totalSpent;
  final int totalPurchases;
  final DateTime? lastPurchaseAt;
  final DateTime createdAt;

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: parseString(json['id'] ?? json['_id']) ?? '',
      name: parseString(json['name']) ?? '',
      phone: parseString(json['phone']),
      address: parseString(json['address']),
      totalSpent: parseDouble(json['totalSpent']),
      totalPurchases: parseInt(json['totalPurchases']),
      lastPurchaseAt: json['lastPurchaseAt'] != null
          ? DateTime.tryParse(json['lastPurchaseAt'].toString())
          : null,
      createdAt: parseDate(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [id, name, phone, totalSpent, totalPurchases];
}
