import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../products/presentation/providers/product_provider.dart';
import '../../../products/domain/entities/product.dart';
import '../../../inventory/data/inventory_repository.dart';
import '../../../inventory/domain/entities/inventory_movement.dart';
import '../../../sales/presentation/screens/new_sale_screen.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedCategory;
  String _sortBy = 'name';

  /// Categories are derived dynamically from loaded products. No hardcoding.

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productsProvider.notifier).fetchProducts(refresh: true);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsState = ref.watch(productsProvider);
    final notifier = ref.read(productsProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Inventory'),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: (v) {
              setState(() => _sortBy = v);
              notifier.fetchProducts(refresh: true, sortBy: v);
            },
            itemBuilder: (_) => [
              _sortItem('name', Icons.sort_by_alpha, 'Name'),
              _sortItem('quantity', Icons.inventory_2_outlined, 'Stock (low first)'),
              _sortItem('sellingPrice', Icons.currency_rupee, 'Price'),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: () => notifier.fetchProducts(refresh: true),
          ),
          AppSpacing.gapSm,
        ],
      ),
      body: Column(
        children: [
          // ── Search + Category filters ──────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              notifier.fetchProducts(refresh: true);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (v) => notifier.fetchProducts(
                    refresh: true,
                    search: v.isEmpty ? null : v,
                    sortBy: _sortBy,
                    category: _selectedCategory,
                  ),
                ),
                const SizedBox(height: 10),
                // Dynamic categories from loaded products
                Builder(builder: (_) {
                  final loadedProducts = productsState.value ?? [];
                  final dynamicCategories = ['All', ...{...loadedProducts.map((p) => p.category)}.toList()..sort()];
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: dynamicCategories.map((cat) {
                        final isAll = cat == 'All';
                        final selected = isAll ? _selectedCategory == null : _selectedCategory == cat;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _selectedCategory = isAll ? null : cat);
                              notifier.fetchProducts(
                                refresh: true,
                                category: isAll ? null : cat,
                                sortBy: _sortBy,
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: selected ? AppColors.primary : AppColors.background,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                              ),
                              child: Text(
                                cat,
                                style: TextStyle(
                                  color: selected ? Colors.white : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
              ],
            ),
          ),
          const Divider(height: 1),

          // ── Summary bar ────────────────────────────────────────────
          if (productsState.hasValue)
            _SummaryBar(products: productsState.value!),

          // ── Product list ───────────────────────────────────────────
          Expanded(
            child: productsState.when(
              loading: () => const LoadingWidget(message: 'Loading inventory...'),
              error: (e, _) => ErrorStateWidget(
                message: e.toString().replaceAll('Exception: ', ''),
                onRetry: () => notifier.fetchProducts(refresh: true),
              ),
              data: (products) {
                final sorted = List<Product>.from(products);
                if (_sortBy == 'quantity') {
                  sorted.sort((a, b) => a.quantity.compareTo(b.quantity));
                } else if (_sortBy == 'sellingPrice') {
                  sorted.sort((a, b) => a.sellingPrice.compareTo(b.sellingPrice));
                }

                if (sorted.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.inventory_2_outlined,
                    title: 'No Products Found',
                    subtitle: 'Try adjusting your search or add new products.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: sorted.length,
                  itemBuilder: (ctx, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ProductInventoryCard(
                      product: sorted[i],
                      onSell: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => NewSaleScreen(preselectedProduct: sorted[i]),
                        ),
                      ),
                      onAdjust: () => _showAdjustSheet(context, sorted[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _sortItem(String value, IconData icon, String label) {
    return PopupMenuItem(
      value: value,
      child: Row(children: [
        Icon(icon, color: _sortBy == value ? AppColors.primary : AppColors.textSecondary, size: 18),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: _sortBy == value ? AppColors.primary : AppColors.textPrimary)),
      ]),
    );
  }

  void _showAdjustSheet(BuildContext context, Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuickAdjustSheet(product: product),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Summary Bar
// ─────────────────────────────────────────────────────────────
class _SummaryBar extends StatelessWidget {
  final List<Product> products;
  const _SummaryBar({required this.products});

  @override
  Widget build(BuildContext context) {
    final total = products.length;
    final lowStock = products.where((p) => p.isLowStock && !p.isOutOfStock).length;
    final outOfStock = products.where((p) => p.isOutOfStock).length;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _StatPill('$total Products', AppColors.primary),
          if (lowStock > 0) ...[const SizedBox(width: 8), _StatPill('$lowStock Low Stock', AppColors.warning)],
          if (outOfStock > 0) ...[const SizedBox(width: 8), _StatPill('$outOfStock Out', AppColors.error)],
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatPill(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Product Inventory Card
// ─────────────────────────────────────────────────────────────
class _ProductInventoryCard extends StatelessWidget {
  final Product product;
  final VoidCallback onSell;
  final VoidCallback onAdjust;

  const _ProductInventoryCard({
    required this.product,
    required this.onSell,
    required this.onAdjust,
  });

  @override
  Widget build(BuildContext context) {
    final isOut = product.isOutOfStock;
    final isLow = !isOut && product.isLowStock;

    Color statusColor = AppColors.success;
    Color statusBg = AppColors.success.withOpacity(0.1);
    String statusLabel = '${product.quantity} in stock';
    IconData statusIcon = Icons.check_circle_outline;

    if (isOut) {
      statusColor = AppColors.error;
      statusBg = AppColors.error.withOpacity(0.1);
      statusLabel = 'Out of stock';
      statusIcon = Icons.cancel_outlined;
    } else if (isLow) {
      statusColor = AppColors.warning;
      statusBg = AppColors.warning.withOpacity(0.1);
      statusLabel = '${product.quantity} — Low stock';
      statusIcon = Icons.warning_amber_rounded;
    }

    return AppCard(
      padding: const EdgeInsets.all(14),
      isAlert: isOut,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withOpacity(0.3)),
            ),
            child: Icon(statusIcon, color: statusColor, size: 22),
          ),
          AppSpacing.gapMd,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${product.category}  •  ${product.color}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    statusLabel,
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${product.sellingPrice.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _ActionBtn(icon: Icons.tune, tooltip: 'Adjust', onTap: onAdjust, color: AppColors.warning),
                  const SizedBox(width: 6),
                  _ActionBtn(
                    icon: Icons.point_of_sale,
                    tooltip: 'Sell',
                    onTap: isOut ? null : onSell,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;

  const _ActionBtn({required this.icon, required this.tooltip, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    final active = onTap != null;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: active ? color.withOpacity(0.1) : AppColors.border.withOpacity(0.4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? color.withOpacity(0.3) : AppColors.border),
          ),
          child: Icon(icon, size: 16, color: active ? color : AppColors.textSecondary),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Quick Adjust Bottom Sheet
// ─────────────────────────────────────────────────────────────
class _QuickAdjustSheet extends ConsumerStatefulWidget {
  final Product product;
  const _QuickAdjustSheet({required this.product});

  @override
  ConsumerState<_QuickAdjustSheet> createState() => _QuickAdjustSheetState();
}

class _QuickAdjustSheetState extends ConsumerState<_QuickAdjustSheet> {
  final _qtyCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _type = 'incoming';
  String _reason = 'new_stock';
  bool _saving = false;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final qty = int.tryParse(_qtyCtrl.text);
    if (qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid quantity'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(inventoryRepositoryProvider);
      await repo.adjustStock(
        productId: widget.product.id,
        quantity: qty,
        type: _movementTypeFrom(_type),
        note: '${_reason.replaceAll('_', ' ')}${_noteCtrl.text.trim().isNotEmpty ? ' — ${_noteCtrl.text.trim()}' : ''}',
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock updated successfully!'), backgroundColor: AppColors.success),
        );
        ref.invalidate(productsProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  MovementType _movementTypeFrom(String s) {
    switch (s) {
      case 'incoming':
        return MovementType.incoming;
      case 'outgoing':
        return MovementType.outgoing;
      default:
        return MovementType.adjustment;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          Row(
            children: [
              const Icon(Icons.tune, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.product.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Stock: ${widget.product.quantity}',
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Type selector
          Row(
            children: [
              _TypeChip(
                label: 'Incoming',
                selected: _type == 'incoming',
                color: AppColors.success,
                onTap: () => setState(() { _type = 'incoming'; _reason = 'new_stock'; }),
              ),
              const SizedBox(width: 8),
              _TypeChip(
                label: 'Outgoing',
                selected: _type == 'outgoing',
                color: AppColors.error,
                onTap: () => setState(() { _type = 'outgoing'; _reason = 'damaged'; }),
              ),
              const SizedBox(width: 8),
              _TypeChip(
                label: 'Set Total',
                selected: _type == 'adjustment',
                color: AppColors.warning,
                onTap: () => setState(() { _type = 'adjustment'; _reason = 'correction'; }),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _reason,
            decoration: InputDecoration(
              labelText: 'Reason',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: _type == 'incoming'
                ? const [
                    DropdownMenuItem(value: 'new_stock', child: Text('New Stock Arrival')),
                    DropdownMenuItem(value: 'return', child: Text('Customer Return')),
                    DropdownMenuItem(value: 'correction', child: Text('Stock Correction')),
                  ]
                : _type == 'outgoing'
                    ? const [
                        DropdownMenuItem(value: 'damaged', child: Text('Damaged / Lost')),
                        DropdownMenuItem(value: 'correction', child: Text('Stock Correction')),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ]
                    : const [
                        DropdownMenuItem(value: 'correction', child: Text('Manual Correction')),
                        DropdownMenuItem(value: 'other', child: Text('Other')),
                      ],
            onChanged: (v) => setState(() => _reason = v ?? _reason),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _qtyCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _type == 'adjustment' ? 'New total stock quantity' : 'Quantity to $_type',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: 'Note (optional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Update Stock', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypeChip({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withOpacity(0.12) : AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? color : AppColors.border, width: selected ? 2 : 1),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? color : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
