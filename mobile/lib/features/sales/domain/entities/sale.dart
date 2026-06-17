import '../../../../core/utils/json_parsers.dart';

class CustomerInfo {
  const CustomerInfo({
    required this.name,
    this.phone,
    this.address,
    this.notes,
  });

  final String name;
  final String? phone;
  final String? address;
  final String? notes;

  factory CustomerInfo.fromJson(Map<String, dynamic> json) {
    return CustomerInfo(
      name: parseString(json['name']) ?? '',
      phone: parseString(json['phone']),
      address: parseString(json['address']),
      notes: parseString(json['notes']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (phone != null) 'phone': phone,
        if (address != null) 'address': address,
        if (notes != null) 'notes': notes,
      };
}

class SaleItem {
  const SaleItem({
    required this.productId,
    required this.name,
    this.sku,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  final String productId;
  final String name;
  final String? sku;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  factory SaleItem.fromJson(Map<String, dynamic> json) {
    return SaleItem(
      productId: parseString(json['productId'] ?? json['_id']) ?? '',
      name: parseString(json['name']) ?? '',
      sku: json['sku'] as String?,
      quantity: parseInt(json['quantity']),
      unitPrice: parseDouble(json['unitPrice']),
      totalPrice: parseDouble(json['totalPrice']),
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
      };
}

class Sale {
  const Sale({
    required this.id,
    required this.receiptNumber,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    this.customer,
    this.cashierName,
  });

  final String id;
  final String receiptNumber;
  final List<SaleItem> items;
  final double subtotal;
  final double discount;
  final double tax;
  final double total;
  final String paymentMethod;
  final String status;
  final DateTime createdAt;
  final CustomerInfo? customer;
  final String? cashierName;

  factory Sale.fromJson(Map<String, dynamic> json) {
    String? cashierName;
    final cashier = json['cashierId'];
    if (cashier is Map<String, dynamic>) {
      final fn = parseString(cashier['firstName']) ?? '';
      final ln = parseString(cashier['lastName']) ?? '';
      cashierName = '$fn $ln'.trim();
    }

    return Sale(
      id: parseString(json['id'] ?? json['_id']) ?? '',
      receiptNumber: parseString(json['receiptNumber']) ?? '',
      items: (json['items'] as List?)
              ?.map((e) => SaleItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
      subtotal: parseDouble(json['subtotal']),
      discount: parseDouble(json['discount']),
      tax: parseDouble(json['tax']),
      total: parseDouble(json['total']),
      paymentMethod: parseString(json['paymentMethod']) ?? 'cash',
      status: parseString(json['status']) ?? 'completed',
      createdAt: parseDate(json['createdAt']),
      customer: json['customer'] != null
          ? CustomerInfo.fromJson(Map<String, dynamic>.from(json['customer'] as Map))
          : null,
      cashierName: cashierName,
    );
  }
}

