import 'package:equatable/equatable.dart';
import '../../../core/utils/json_parsers.dart';

class Worker extends Equatable {
  const Worker({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    required this.createdAt,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final DateTime createdAt;
  final bool isActive;

  factory Worker.fromJson(Map<String, dynamic> json) {
    final firstName = parseString(json['firstName']) ?? '';
    final lastName = parseString(json['lastName']) ?? '';
    final mergedName = [firstName, lastName].where((p) => p.trim().isNotEmpty).join(' ').trim();

    return Worker(
      id: parseString(json['id'] ?? json['_id']) ?? '',
      name: (parseString(json['name']) ?? mergedName).trim().isNotEmpty
          ? (parseString(json['name']) ?? mergedName).trim()
          : 'Unknown',
      email: parseString(json['email']) ?? '',
      role: parseString(json['role']) ?? 'staff',
      phone: parseString(json['phone']),
      createdAt: parseDate(json['createdAt']),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Worker copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? phone,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return Worker(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, email, role, phone, createdAt, isActive];
}
