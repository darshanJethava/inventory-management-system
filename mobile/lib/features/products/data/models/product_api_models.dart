import 'product_model.dart';
import '../../../../core/utils/json_parsers.dart';

class PaginatedProductsResponse {
  final List<ProductModel> products;
  final PaginationData pagination;

  const PaginatedProductsResponse({
    required this.products,
    required this.pagination,
  });

  factory PaginatedProductsResponse.fromJson(Map<String, dynamic> json) {
    return PaginatedProductsResponse(
      products: (json['products'] as List? ?? [])
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      pagination: PaginationData.fromJson(
        json['pagination'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class PaginationData {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const PaginationData({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PaginationData.fromJson(Map<String, dynamic> json) {
    return PaginationData(
      total: parseInt(json['total']),
      page: parseInt(json['page'], defaultValue: 1),
      limit: parseInt(json['limit'], defaultValue: 20),
      totalPages: parseInt(json['totalPages'], defaultValue: 1),
    );
  }
}
