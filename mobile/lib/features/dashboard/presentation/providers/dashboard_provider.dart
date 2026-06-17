import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/utils/json_parsers.dart';

// ──────────────────────────────────────────────────────────────────────────────
// Domain model
// ──────────────────────────────────────────────────────────────────────────────
class DashboardOverview {
  const DashboardOverview({
    required this.totalProducts,
    required this.totalStock,
    required this.inventoryValue,
    required this.lowStockCount,
    required this.todaysSalesTotal,
    required this.todaysSalesCount,
    required this.monthlyRevenue,
    required this.monthlySalesCount,
    required this.monthlyProfit,
    required this.recentSales,
  });

  final int totalProducts;
  final int totalStock;
  final double inventoryValue;
  final int lowStockCount;
  final double todaysSalesTotal;
  final int todaysSalesCount;
  final double monthlyRevenue;
  final int monthlySalesCount;
  final double monthlyProfit;
  final List<RecentSaleSummary> recentSales;

  factory DashboardOverview.empty() => const DashboardOverview(
        totalProducts: 0,
        totalStock: 0,
        inventoryValue: 0,
        lowStockCount: 0,
        todaysSalesTotal: 0,
        todaysSalesCount: 0,
        monthlyRevenue: 0,
        monthlySalesCount: 0,
        monthlyProfit: 0,
        recentSales: [],
      );

  factory DashboardOverview.fromJson(Map<String, dynamic> json) {
    final overview = json['overview'] as Map<String, dynamic>;
    final rawSales = json['recentSales'] as List? ?? [];
    return DashboardOverview(
      totalProducts: parseInt(overview['totalProducts']),
      totalStock: parseInt(overview['totalStock']),
      inventoryValue: parseDouble(overview['inventoryValue']),
      lowStockCount: parseInt(overview['lowStockCount']),
      todaysSalesTotal: parseDouble(overview['todaysSalesTotal']),
      todaysSalesCount: parseInt(overview['todaysSalesCount']),
      monthlyRevenue: parseDouble(overview['monthlyRevenue']),
      monthlySalesCount: parseInt(overview['monthlySalesCount']),
      monthlyProfit: parseDouble(overview['monthlyProfit']),
      recentSales: rawSales.map((s) => RecentSaleSummary.fromJson(s as Map<String, dynamic>)).toList(),
    );
  }
}

class RecentSaleSummary {
  const RecentSaleSummary({
    required this.id,
    required this.receiptNumber,
    required this.total,
    required this.paymentMethod,
    required this.itemCount,
    required this.createdAt,
  });

  final String id;
  final String receiptNumber;
  final double total;
  final String paymentMethod;
  final int itemCount;
  final DateTime createdAt;

  factory RecentSaleSummary.fromJson(Map<String, dynamic> json) {
    return RecentSaleSummary(
      id: parseString(json['id'] ?? json['_id']) ?? '',
      receiptNumber: parseString(json['receiptNumber']) ?? '',
      total: parseDouble(json['total']),
      paymentMethod: parseString(json['paymentMethod']) ?? '',
      itemCount: parseInt(json['itemCount']),
      createdAt: parseDate(json['createdAt']),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Provider
// ──────────────────────────────────────────────────────────────────────────────
final dashboardProvider =
    StateNotifierProvider<DashboardNotifier, AsyncValue<DashboardOverview>>((ref) {
  final dio = ref.watch(authDioProvider);
  return DashboardNotifier(dio);
});

class DashboardNotifier extends StateNotifier<AsyncValue<DashboardOverview>> {
  DashboardNotifier(this._dio) : super(const AsyncValue.loading()) {
    fetch();
  }

  final dynamic _dio;

  Future<void> fetch() async {
    state = const AsyncValue.loading();
    try {
      final response = await _dio.get(ApiConstants.rest('/dashboard'));
      final payload = response.data;
      if (payload is! Map<String, dynamic>) {
        throw Exception('Invalid dashboard response');
      }
      if (payload['success'] == true) {
        state = AsyncValue.data(
          DashboardOverview.fromJson(payload['data'] as Map<String, dynamic>),
        );
      } else {
        final message = payload['message'] ?? payload['error']?['message'];
        throw Exception(message ?? 'Failed to load dashboard');
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
