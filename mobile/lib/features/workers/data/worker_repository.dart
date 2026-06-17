import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../domain/worker_model.dart';

class WorkerRepository {
  final Dio _dio;
  WorkerRepository({required Dio dio}) : _dio = dio;

  Future<List<Worker>> getWorkers() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiConstants.rest('/workers'));
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch workers');
      }
      final list = data['data'] as List? ?? [];
      return list.map((e) => Worker.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Worker> getWorker(String id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiConstants.rest('/workers/$id'));
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Worker not found');
      }
      return Worker.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Worker> createWorker(Map<String, dynamic> payload) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/workers'),
        data: payload,
      );
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to create worker');
      }
      return Worker.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Worker> updateWorker(String id, Map<String, dynamic> payload) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiConstants.rest('/workers/$id'),
        data: payload,
      );
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to update worker');
      }
      return Worker.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteWorker(String id) async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(ApiConstants.rest('/workers/$id'));
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to delete worker');
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getWorkerSales(String id, {int page = 1}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/workers/$id/sales'),
        queryParameters: {'page': page, 'limit': 20},
      );
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch worker sales');
      }
      return data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
