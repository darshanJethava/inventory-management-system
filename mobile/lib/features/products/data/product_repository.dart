import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../domain/entities/product.dart';
import 'models/product_api_models.dart';
import 'models/product_model.dart';

class ProductRepository {
  ProductRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<PaginatedProductsResponse> getProducts({
    int page = 1,
    int limit = 20,
    String? search,
    String? category,
    bool? lowStock,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/products'),
        queryParameters: {
          'page': page,
          'limit': limit,
          if (search != null && search.isNotEmpty) 'search': search,
          if (category != null && category.isNotEmpty) 'category': category,
          if (lowStock == true) 'lowStock': 'true',
        },
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch products');
      }

      return PaginatedProductsResponse.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Product> getProduct(String id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiConstants.rest('/products/$id'),
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to fetch product');
      }

      return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Product> createProduct(Map<String, dynamic> payload) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiConstants.rest('/products'),
        data: payload,
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to create product');
      }

      return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Product> updateProduct(String id, Map<String, dynamic> payload) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiConstants.rest('/products/$id'),
        data: payload,
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to update product');
      }

      return ProductModel.fromJson(data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      final res = await _dio.delete<Map<String, dynamic>>(
        ApiConstants.rest('/products/$id'),
      );
      
      final data = res.data;
      if (data == null || data['success'] != true) {
        throw ApiException(data?['error']?['message'] ?? 'Failed to delete product');
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
