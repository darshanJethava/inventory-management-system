import 'auth_user_model.dart';

class LoginResponsePayload {
  const LoginResponsePayload({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUserModel user;
  final String accessToken;
  final String refreshToken;

  factory LoginResponsePayload.fromJson(Map<String, dynamic> json) {
    return LoginResponsePayload(
      user: AuthUserModel.fromJson(json['user'] as Map<String, dynamic>),
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
    );
  }
}
