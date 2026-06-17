import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/entities/auth_user.dart';
import 'models/auth_api_models.dart';
import 'models/auth_user_model.dart';

class AuthRepository {
  AuthRepository({required Dio dio, required TokenStorage tokenStorage})
      : _dio = dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<LoginResponsePayload> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/auth/login'),
        data: {'email': email.trim(), 'password': password},
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Login failed');
      }

      return LoginResponsePayload.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<LoginResponsePayload> registerOwner({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String businessName,
    String? phone,
    String? businessType,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/auth/register'),
        data: {
          'email': email.trim(),
          'password': password,
          'firstName': firstName.trim(),
          'lastName': lastName.trim(),
          'businessName': businessName.trim(),
          if (phone != null && phone.isNotEmpty) 'phone': phone.trim(),
          if (businessType != null && businessType.isNotEmpty)
            'businessType': businessType.trim(),
        },
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Registration failed');
      }

      return LoginResponsePayload.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<AuthUser> fetchMe({required String accessToken}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/auth/me'),
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch user profile');
      }

      return AuthUserModel.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<LoginResponsePayload?> restoreSession() async {
    final access = await _tokenStorage.readAccessToken();
    final refresh = await _tokenStorage.readRefreshToken();
    if (access == null || refresh == null) return null;

    try {
      final me = await fetchMe(accessToken: access);
      return LoginResponsePayload(
        user: me as AuthUserModel,
        accessToken: access,
        refreshToken: refresh,
      );
    } on ApiException catch (e) {
      // Network/timeout errors (statusCode == null) — server unreachable.
      // Don't rethrow; just try to refresh or give up gracefully.
      if (e.statusCode != null && e.statusCode != 401) rethrow;
      try {
        final refreshed = await refreshTokens(refreshToken: refresh);
        await persistTokens(refreshed);
        return refreshed;
      } catch (_) {
        // Refresh also failed (network down or token expired) — clear and
        // let the user log in again from the login screen.
        await _tokenStorage.clearAll();
        return null;
      }
    }
  }

  Future<LoginResponsePayload> refreshTokens({required String refreshToken}) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/auth/refresh'),
        data: {'refreshToken': refreshToken},
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Token refresh failed');
      }

      return LoginResponsePayload.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> logout() async {
    final access = await _tokenStorage.readAccessToken();
    try {
      if (access != null) {
        await _dio.post<Map<String, dynamic>>(
          ApiConstants.rest('/auth/logout'),
          options: Options(headers: {'Authorization': 'Bearer $access'}),
        );
      }
    } catch (_) {
    } finally {
      await _tokenStorage.clearAll();
    }
  }

  Future<void> persistTokens(LoginResponsePayload payload) {
    return _tokenStorage.saveTokens(
      accessToken: payload.accessToken,
      refreshToken: payload.refreshToken,
    );
  }

  Future<AuthUser> updateProfile({
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiConstants.rest('/auth/me'),
        data: {
          if (firstName != null && firstName.isNotEmpty) 'firstName': firstName.trim(),
          if (lastName != null && lastName.isNotEmpty) 'lastName': lastName.trim(),
          if (phone != null) 'phone': phone.trim(),
        },
      );
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to update profile');
      }
      return AuthUserModel.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

}

