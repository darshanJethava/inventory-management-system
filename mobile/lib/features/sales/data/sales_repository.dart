import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../domain/entities/sale.dart';

class SalesRepository {
  final Dio dio;

  SalesRepository({required this.dio});

  Future<Sale> createSale(Map<String, dynamic> saleData) async {
    try {
      final response = await dio.post(
        ApiConstants.rest('/sales'),
        data: saleData,
      );

      final data = response.data;
      if (data != null && data['success'] == true) {
        return Sale.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to create sale: Invalid response format');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Sale> getSale(String id) async {
    try {
      final response = await dio.get(ApiConstants.rest('/sales/$id'));
      final data = response.data;
      if (data != null && data['success'] == true) {
        return Sale.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception('Failed to fetch sale');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<Sale>> getSales({int page = 1, int limit = 20}) async {
    try {
      final response = await dio.get(
        ApiConstants.rest('/sales'),
        queryParameters: {
          'page': page,
          'limit': limit,
        },
      );

      final data = response.data;
      if (data != null && data['success'] == true) {
        final List salesData = data['data']['sales'] as List;
        return salesData.map((e) => Sale.fromJson(e as Map<String, dynamic>)).toList();
      }
      throw Exception('Failed to fetch sales');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

