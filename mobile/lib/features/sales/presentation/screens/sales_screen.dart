import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/route_paths.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../providers/sales_provider.dart';
import '../../domain/entities/sale.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  final _currencyFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    final salesState = ref.watch(salesProvider);
    final notifier = ref.read(salesProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sales History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Refresh',
            onPressed: () => notifier.fetchSales(refresh: true),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new_sale_fab',
        onPressed: () => context.push(RoutePaths.newSale),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Sale', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: salesState.when(
        loading: () => const LoadingWidget(message: 'Loading sales...'),
        error: (e, _) => ErrorStateWidget(
          message: e.toString().replaceAll('Exception: ', ''),
          onRetry: () => notifier.fetchSales(refresh: true),
          onGoHome: () => context.go('/dashboard'),
        ),
        data: (sales) {
          if (sales.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No Sales Yet',
              subtitle: 'Tap "New Sale" to record your first sale.',
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => notifier.fetchSales(refresh: true),
            child: NotificationListener<ScrollNotification>(
              onNotification: (info) {
                if (!salesState.isLoading &&
                    notifier.hasMore &&
                    info.metrics.pixels >= info.metrics.maxScrollExtent - 300) {
                  notifier.fetchSales();
                }
                return false;
              },
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                itemCount: sales.length + (notifier.hasMore ? 1 : 0),
                itemBuilder: (_, index) {
                  if (index == sales.length) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SaleCard(
                      sale: sales[index],
                      fmt: _currencyFmt,
                      onTap: () => context.push(RoutePaths.saleDetailPath(sales[index].id)),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Premium Sale Card
// ─────────────────────────────────────────────────────────────
class _SaleCard extends StatelessWidget {
  final Sale sale;
  final NumberFormat fmt;
  final VoidCallback onTap;
  const _SaleCard({required this.sale, required this.fmt, required this.onTap});

  static const _payColors = {
    'cash':  AppColors.paymentCash,
    'card':  AppColors.paymentCard,
    'upi':   AppColors.paymentUpi,
    'other': AppColors.paymentOther,
  };

  @override
  Widget build(BuildContext context) {
    final payColor = _payColors[sale.paymentMethod] ?? AppColors.paymentOther;
    final dateStr = DateFormat('d MMM yyyy').format(sale.createdAt.toLocal());
    final timeStr = DateFormat('h:mm a').format(sale.createdAt.toLocal());

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            // Receipt icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.receipt_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sale.receiptNumber,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateStr · $timeStr',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  if (sale.customer != null) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.person_outline, size: 11, color: AppColors.textHint),
                      const SizedBox(width: 3),
                      Text(sale.customer!.name,
                          style: const TextStyle(color: AppColors.textHint, fontSize: 11)),
                    ]),
                  ],
                  const SizedBox(height: 6),
                  Row(children: [
                    _Chip('${sale.items.length} item${sale.items.length == 1 ? '' : 's'}', AppColors.textSecondary),
                    const SizedBox(width: 6),
                    _Chip(sale.paymentMethod.toUpperCase(), payColor),
                  ]),
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  fmt.format(sale.total),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 16),
                ),
                const SizedBox(height: 4),
                const Icon(Icons.chevron_right_rounded, color: AppColors.textHint, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
