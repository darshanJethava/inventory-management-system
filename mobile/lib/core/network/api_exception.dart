import 'package:dio/dio.dart';

enum ApiErrorType {
  timeout,
  connection,
  unauthorized,
  forbidden,
  notFound,
  server,
  badResponse,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.type = ApiErrorType.unknown});

  final String message;
  final int? statusCode;
  final ApiErrorType type;

  factory ApiException.fromDio(DioException e) {
    final status = e.response?.statusCode;
    final serverMessage = _extractServerMessage(e.response?.data);

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return ApiException(
          serverMessage ?? 'Request timed out. Please try again.',
          statusCode: status,
          type: ApiErrorType.timeout,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          serverMessage ??
              'Cannot reach the server. Check your network or verify the backend is running.',
          statusCode: status,
          type: ApiErrorType.connection,
        );
      case DioExceptionType.cancel:
        return ApiException(
          serverMessage ?? 'Request was cancelled.',
          statusCode: status,
          type: ApiErrorType.cancelled,
        );
      case DioExceptionType.badResponse:
        return ApiException(
          serverMessage ?? _mapStatusMessage(status),
          statusCode: status,
          type: _mapStatusType(status),
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return ApiException(
          serverMessage ?? 'Network error. Please try again.',
          statusCode: status,
          type: ApiErrorType.unknown,
        );
    }
  }

  static String? _extractServerMessage(dynamic payload) {
    if (payload is Map) {
      final err = payload['error'];
      if (err is Map && err['message'] is String) {
        return err['message'] as String;
      }
      if (payload['message'] is String) {
        return payload['message'] as String;
      }
    }
    return null;
  }

  static String _mapStatusMessage(int? status) {
    switch (status) {
      case 401:
        return 'Authentication failed. Please log in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'Requested resource was not found.';
      case 409:
        return 'Request could not be completed due to a conflict.';
      default:
        if (status != null && status >= 500) {
          return 'Server error. Please try again later.';
        }
        return 'Unexpected response from the server.';
    }
  }

  static ApiErrorType _mapStatusType(int? status) {
    switch (status) {
      case 401:
        return ApiErrorType.unauthorized;
      case 403:
        return ApiErrorType.forbidden;
      case 404:
        return ApiErrorType.notFound;
      default:
        if (status != null && status >= 500) {
          return ApiErrorType.server;
        }
        return ApiErrorType.badResponse;
    }
  }

  @override
  String toString() => message;
}
