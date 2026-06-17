import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../domain/customer.dart';

class CustomerRepository {
  final Dio _dio;
  CustomerRepository({required Dio dio}) : _dio = dio;

  Future<List<Customer>> getCustomers({int page = 1, String? search}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/customers'),
        queryParameters: {
          'page': page,
          'limit': 30,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch customers');
      }
      final list = (data['data']?['customers'] as List?) ?? [];
      return list.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> getCustomerDetail(String id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(ApiConstants.rest('/customers/$id'));
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Customer not found');
      }
      return data['data'] as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
