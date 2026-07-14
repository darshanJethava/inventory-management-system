import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../products/presentation/providers/product_provider.dart';
import '../../../products/domain/entities/product.dart';
import '../providers/sales_provider.dart';

// ─── Cart Item Model ──────────────────────────────────────────
class CartItem {
  final Product product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});
  double get subtotal => product.sellingPrice * quantity;
}

// ─── Screen ───────────────────────────────────────────────────
class NewSaleScreen extends ConsumerStatefulWidget {
  final Product? preselectedProduct;
  const NewSaleScreen({super.key, this.preselectedProduct});

  @override
  ConsumerState<NewSaleScreen> createState() => _NewSaleScreenState();
}

class _NewSaleScreenState extends ConsumerState<NewSaleScreen>
    with SingleTickerProviderStateMixin {
  final List<CartItem> _cart = [];
  bool _isProcessing = false;
  String _paymentMethod = 'cash';
  bool _showCustomer = false;

  final _searchCtrl = TextEditingController();
  final _custNameCtrl = TextEditingController();
  final _custPhoneCtrl = TextEditingController();
  final _custAddressCtrl = TextEditingController();
  final _custNotesCtrl = TextEditingController();

  final _cartScrollCtrl = ScrollController();
  late final AnimationController _customerAnimCtrl;

  double get _subtotal => _cart.fold(0.0, (s, i) => s + i.subtotal);

  static const _paymentMethods = {
    'cash': ('Cash', Icons.money_rounded, AppColors.paymentCash),
    'card': ('Card', Icons.credit_card_rounded, AppColors.paymentCard),
    'upi':  ('UPI',  Icons.qr_code_rounded,   AppColors.paymentUpi),
    'other':('Other',Icons.more_horiz_rounded, AppColors.paymentOther),
  };

  @override
  void initState() {
    super.initState();
    _customerAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    if (widget.preselectedProduct != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _addToCart(widget.preselectedProduct!);
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _custNameCtrl.dispose();
    _custPhoneCtrl.dispose();
    _custAddressCtrl.dispose();
    _custNotesCtrl.dispose();
    _cartScrollCtrl.dispose();
    _customerAnimCtrl.dispose();
    super.dispose();
  }

  // ── Cart operations ────────────────────────────────────────
  void _addToCart(Product product) {
    if (product.quantity <= 0) {
      _showSnack('${product.name} is out of stock', isError: true);
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      final idx = _cart.indexWhere((i) => i.product.id == product.id);
      if (idx >= 0) {
        if (_cart[idx].quantity < product.quantity) {
          _cart[idx].quantity++;
        } else {
          _showSnack('Cannot exceed available stock (${product.quantity})', isError: false);
        }
      } else {
        _cart.add(CartItem(product: product));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_cartScrollCtrl.hasClients) {
            _cartScrollCtrl.animateTo(
              _cartScrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });
  }

  void _removeFromCart(int index) {
    HapticFeedback.mediumImpact();
    setState(() => _cart.removeAt(index));
  }

  void _updateQty(int index, int newQty) {
    if (newQty <= 0) {
      _removeFromCart(index);
    } else if (newQty <= _cart[index].product.quantity) {
      setState(() => _cart[index].quantity = newQty);
    }
  }

  void _toggleCustomer() {
    setState(() => _showCustomer = !_showCustomer);
    if (_showCustomer) {
      _customerAnimCtrl.forward();
    } else {
      _customerAnimCtrl.reverse();
    }
  }

  void _showSnack(String message, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.warning,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Process sale ───────────────────────────────────────────
  Future<void> _processSale() async {
    if (_cart.isEmpty) return;
    HapticFeedback.mediumImpact();
    setState(() => _isProcessing = true);
    try {
      final items = _cart
          .map((i) => {'productId': i.product.id, 'quantity': i.quantity})
          .toList();

      Map<String, dynamic>? customer;
      if (_showCustomer && _custNameCtrl.text.trim().isNotEmpty) {
        customer = {
          'name': _custNameCtrl.text.trim(),
          if (_custPhoneCtrl.text.trim().isNotEmpty) 'phone': _custPhoneCtrl.text.trim(),
          if (_custAddressCtrl.text.trim().isNotEmpty) 'address': _custAddressCtrl.text.trim(),
          if (_custNotesCtrl.text.trim().isNotEmpty) 'notes': _custNotesCtrl.text.trim(),
        };
      }

      await ref.read(salesProvider.notifier).processSale(
            items: items,
            paymentMethod: _paymentMethod,
            customer: customer,
          );

      HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(children: [
              Icon(Icons.check_circle, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Sale completed successfully!'),
            ]),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width > 700;

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('New Sale'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          if (_cart.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_cart.length} item${_cart.length == 1 ? '' : 's'}  •  ₹${_subtotal.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: isWide
          ? Row(children: [
              Expanded(flex: 5, child: _ProductPanel(
                searchCtrl: _searchCtrl,
                onAddToCart: _addToCart,
                onSearch: (v) => ref.read(productsProvider.notifier).fetchProducts(
                      refresh: true, search: v.isEmpty ? null : v,
                    ),
              )),
              Container(width: 1, color: AppColors.border),
              Expanded(flex: 4, child: _buildCartSide()),
            ])
          : Column(children: [
              Expanded(flex: 5, child: _ProductPanel(
                searchCtrl: _searchCtrl,
                onAddToCart: _addToCart,
                onSearch: (v) => ref.read(productsProvider.notifier).fetchProducts(
                      refresh: true, search: v.isEmpty ? null : v,
                    ),
              )),
              Container(height: 1, color: AppColors.border),
              Expanded(flex: 6, child: _buildCartSide()),
            ]),
    );
  }

  Widget _buildCartSide() {
    final currencyFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Container(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Scrollable Cart + Customer area ──────────────────
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Cart header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.shopping_cart_outlined, color: AppColors.primary, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Cart (${_cart.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary),
                          ),
                          const Spacer(),
                          if (_cart.isNotEmpty)
                            TextButton(
                              onPressed: () => setState(() => _cart.clear()),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text('Clear', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),

                    // Cart items
                    _cart.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                'Tap a product to add it to the cart',
                                style: TextStyle(color: AppColors.textHint, fontSize: 13),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _cartScrollCtrl,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            itemCount: _cart.length,
                            itemBuilder: (ctx, i) => _CartItemRow(
                              item: _cart[i],
                              onIncrease: () => _updateQty(i, _cart[i].quantity + 1),
                              onDecrease: () => _updateQty(i, _cart[i].quantity - 1),
                              onRemove: () => _removeFromCart(i),
                            ),
                          ),

                    const Divider(height: 1),

                    // Customer section
                    _CustomerToggle(
                      isExpanded: _showCustomer,
                      onToggle: _toggleCustomer,
                    ),

                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      child: _showCustomer
                          ? _CustomerForm(
                              nameCtrl: _custNameCtrl,
                              phoneCtrl: _custPhoneCtrl,
                              addressCtrl: _custAddressCtrl,
                              notesCtrl: _custNotesCtrl,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),

            // ── Payment + total + process ────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  // Payment method chips
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _paymentMethods.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final key = _paymentMethods.keys.elementAt(i);
                        final (label, icon, color) = _paymentMethods[key]!;
                        final selected = _paymentMethod == key;
                        return GestureDetector(
                          onTap: () => setState(() => _paymentMethod = key),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected ? color.withValues(alpha: 0.12) : AppColors.background,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: selected ? color : AppColors.border,
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 14, color: selected ? color : AppColors.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: selected ? color : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Total + Process button
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total', style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
                          Text(
                            currencyFmt.format(_subtotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              color: AppColors.primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: _cart.isEmpty || _isProcessing ? null : _processSale,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.border,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            icon: _isProcessing
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.check_circle_outline_rounded, size: 20),
                            label: Text(
                              _isProcessing ? 'Processing...' : 'Confirm Sale',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Product Panel
// ─────────────────────────────────────────────────────────────
class _ProductPanel extends ConsumerStatefulWidget {
  final TextEditingController searchCtrl;
  final Function(Product) onAddToCart;
  final Function(String) onSearch;

  const _ProductPanel({
    required this.searchCtrl,
    required this.onAddToCart,
    required this.onSearch,
  });

  @override
  ConsumerState<_ProductPanel> createState() => _ProductPanelState();
}

class _ProductPanelState extends ConsumerState<_ProductPanel> {
  String? _selectedCategory;
  // No hardcoded categories — derived dynamically from loaded products

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider); // AsyncValue<List<Product>>

    // Derive categories dynamically from loaded products
    final dynamicCategories = productsAsync.maybeWhen(
      data: (products) {
        final cats = products.map((p) => p.category).where((c) => c.isNotEmpty).toSet().toList()..sort();
        return ['All', ...cats];
      },
      orElse: () => ['All'],
    );

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          color: AppColors.surface,
          child: TextField(
            controller: widget.searchCtrl,
            decoration: InputDecoration(
              hintText: 'Search products...',
              hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textHint, size: 20),
              suffixIcon: widget.searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        widget.searchCtrl.clear();
                        widget.onSearch('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: widget.onSearch,
          ),
        ),

        // Category chips — built dynamically from actual product categories
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: dynamicCategories.map((cat) {
                final isAll = cat == 'All';
                final selected = isAll ? _selectedCategory == null : _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = isAll ? null : cat);
                      ref.read(productsProvider.notifier).fetchProducts(
                            refresh: true,
                            category: isAll ? null : cat,
                          );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),

        const Divider(height: 1),

        // Product list — properly typed AsyncValue
        Expanded(
          child: productsAsync.when(
            loading: () => const LoadingWidget(message: 'Loading products...'),
            error: (e, _) => ErrorStateWidget(
              message: e.toString().replaceAll('Exception: ', ''),
              onRetry: () => ref.read(productsProvider.notifier).fetchProducts(refresh: true),
            ),
            data: (products) {
              if (products.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.inventory_2_outlined,
                  title: 'No Products',
                  subtitle: 'No products match your search.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: products.length,
                itemBuilder: (_, i) => _ProductRow(
                  product: products[i],
                  onAdd: () => widget.onAddToCart(products[i]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Product Row
// ─────────────────────────────────────────────────────────────
class _ProductRow extends StatelessWidget {
  final Product product;
  final VoidCallback onAdd;
  const _ProductRow({required this.product, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final isOut = product.quantity <= 0;
    final isLow = !isOut && product.isLowStock;

    Color statusColor = AppColors.success;
    if (isOut) statusColor = AppColors.error;
    else if (isLow) statusColor = AppColors.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isOut ? AppColors.error.withValues(alpha: 0.03) : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: isOut ? null : onAdd,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isOut
                    ? AppColors.error.withValues(alpha: 0.2)
                    : isLow
                        ? AppColors.warning.withValues(alpha: 0.3)
                        : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                // Status dot
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isOut ? AppColors.textHint : AppColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${product.category}  •  ${isOut ? 'Out of stock' : '${product.quantity} left'}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isOut ? AppColors.error : isLow ? AppColors.warning : AppColors.textSecondary,
                          fontWeight: isOut || isLow ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '₹${product.sellingPrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedOpacity(
                  opacity: isOut ? 0.3 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: isOut ? AppColors.border : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: isOut ? AppColors.textHint : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Cart Item Row
// ─────────────────────────────────────────────────────────────
class _CartItemRow extends StatelessWidget {
  final CartItem item;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onRemove;
  const _CartItemRow({required this.item, required this.onIncrease, required this.onDecrease, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '₹${item.product.sellingPrice.toStringAsFixed(0)} each',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          // Qty stepper
          Row(
            children: [
              _StepButton(icon: Icons.remove, onTap: onDecrease, isDestructive: item.quantity == 1),
              SizedBox(
                width: 30,
                child: Text(
                  '${item.quantity}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              _StepButton(icon: Icons.add, onTap: onIncrease),
            ],
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(
              '₹${item.subtotal.toStringAsFixed(0)}',
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 13),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close_rounded, size: 16, color: AppColors.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;
  const _StepButton({required this.icon, required this.onTap, this.isDestructive = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: isDestructive ? AppColors.error.withValues(alpha: 0.08) : AppColors.background,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: isDestructive ? AppColors.error.withValues(alpha: 0.3) : AppColors.border),
        ),
        child: Icon(icon, size: 14, color: isDestructive ? AppColors.error : AppColors.textPrimary),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Customer Toggle
// ─────────────────────────────────────────────────────────────
class _CustomerToggle extends StatelessWidget {
  final bool isExpanded;
  final VoidCallback onToggle;
  const _CustomerToggle({required this.isExpanded, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: isExpanded ? AppColors.primary.withValues(alpha: 0.04) : AppColors.surface,
        child: Row(
          children: [
            Icon(
              isExpanded ? Icons.person_rounded : Icons.person_add_outlined,
              size: 17,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              isExpanded ? 'Hide customer details' : 'Add customer (optional)',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const Spacer(),
            AnimatedRotation(
              turns: isExpanded ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primary, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Customer Form
// ─────────────────────────────────────────────────────────────
class _CustomerForm extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController notesCtrl;

  const _CustomerForm({
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.addressCtrl,
    required this.notesCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _MiniField(ctrl: nameCtrl, label: 'Customer name', icon: Icons.person_outline)),
              const SizedBox(width: 10),
              Expanded(child: _MiniField(ctrl: phoneCtrl, label: 'Phone', icon: Icons.phone_outlined, keyboard: TextInputType.phone)),
            ],
          ),
          const SizedBox(height: 8),
          _MiniField(ctrl: addressCtrl, label: 'Address (optional)', icon: Icons.location_on_outlined),
        ],
      ),
    );
  }
}

class _MiniField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final TextInputType? keyboard;
  const _MiniField({required this.ctrl, required this.label, required this.icon, this.keyboard});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 12),
        prefixIcon: Icon(icon, size: 16, color: AppColors.textSecondary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        isDense: true,
      ),
    );
  }
}
