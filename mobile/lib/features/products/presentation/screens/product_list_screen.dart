import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../providers/product_provider.dart';
import '../../domain/entities/product.dart';
import '../screens/add_product_screen.dart' show kColorMap;

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  String? _selectedColor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productsProvider.notifier).fetchProducts(refresh: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productsProvider);
    final notifier = ref.read(productsProvider.notifier);
    final isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Refresh',
            onPressed: () => notifier.fetchProducts(refresh: true),
          ),
          AppSpacing.gapSm,
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/products/add'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add),
        label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // ─── Search + Filter Bar ────────────────────────────────────────
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 40 : AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            color: AppColors.surface,
            child: Column(
              children: [
                // Search
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name, category...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  onChanged: (val) {
                    notifier.fetchProducts(refresh: true, search: val.isEmpty ? null : val);
                  },
                ),
                AppSpacing.gapMd,
                // Color filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All',
                        isSelected: _selectedColor == null,
                        onTap: () {
                          setState(() => _selectedColor = null);
                          notifier.fetchProducts(refresh: true);
                        },
                      ),
                      const SizedBox(width: 8),
                      ...['Red', 'Blue', 'Black', 'White', 'Green', 'Yellow', 'Gray', 'Brown'].map(
                        (color) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _ColorFilterChip(
                            color: color,
                            isSelected: _selectedColor == color,
                            onTap: () {
                              setState(() => _selectedColor = color == _selectedColor ? null : color);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // ─── Product List ───────────────────────────────────────────────
          Expanded(
            child: productsState.when(
              loading: () => const LoadingWidget(message: 'Loading products...'),
              error: (e, st) => ErrorStateWidget(
                message: e.toString().replaceAll('Exception: ', ''),
                onRetry: () => notifier.fetchProducts(refresh: true),
              ),
              data: (products) {
                final filtered = _selectedColor != null
                    ? products.where((p) => p.color == _selectedColor).toList()
                    : products;

                if (filtered.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.inventory_2_outlined,
                    title: 'No Products Yet',
                    subtitle: 'Add your first product to start tracking your inventory.',
                    actionLabel: 'Add First Product',
                    onAction: () => context.push('/products/add'),
                  );
                }

                return NotificationListener<ScrollNotification>(
                  onNotification: (scrollInfo) {
                    if (!productsState.isLoading &&
                        notifier.hasMore &&
                        scrollInfo.metrics.pixels >=
                            scrollInfo.metrics.maxScrollExtent - 300) {
                      notifier.fetchProducts();
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 40 : AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    itemCount: filtered.length + (notifier.hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filtered.length) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _ProductCard(product: filtered[index]),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _ColorFilterChip extends StatelessWidget {
  final String color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ColorFilterChip({
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight.withOpacity(0.1) : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: kColorMap[color],
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black12),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              color,
              style: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final isLow = product.isLowStock;
    final isOut = product.isOutOfStock;

    Color statusColor = AppColors.success;
    Color statusBg = AppColors.success.withOpacity(0.1);
    String statusLabel = '${product.quantity} In Stock';
    IconData statusIcon = Icons.check_circle_outline;

    if (isOut) {
      statusColor = AppColors.error;
      statusBg = AppColors.error.withOpacity(0.1);
      statusLabel = 'Out of Stock';
      statusIcon = Icons.cancel_outlined;
    } else if (isLow) {
      statusColor = AppColors.warning;
      statusBg = AppColors.warning.withOpacity(0.1);
      statusLabel = '${product.quantity} Low Stock';
      statusIcon = Icons.warning_amber_rounded;
    }

    final dotColor = kColorMap[product.color] ?? Colors.grey;

    return AppCard(
      padding: AppSpacing.edgeInsetsMd,
      isAlert: isOut,
      child: Row(
        children: [
          // Color dot
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: dotColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black12),
                ),
              ),
            ),
          ),
          AppSpacing.gapMd,
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.category}  •  ${product.color}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                AppSpacing.gapSm,
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppSpacing.gapSm,
          // Price
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${product.sellingPrice.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}
