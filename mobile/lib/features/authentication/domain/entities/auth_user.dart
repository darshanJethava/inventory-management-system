import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.businessId,
    this.phone,
    this.isActive = true,
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String businessId;
  final String? phone;
  final bool isActive;

  String get displayName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [
        id,
        email,
        firstName,
        lastName,
        role,
        businessId,
        phone,
        isActive,
      ];

  AuthUser copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    String? role,
    String? businessId,
    String? phone,
    bool? isActive,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      businessId: businessId ?? this.businessId,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
    );
  }
}
