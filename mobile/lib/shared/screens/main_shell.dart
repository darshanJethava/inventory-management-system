import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/route_paths.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/products/presentation/screens/product_list_screen.dart';
import '../../features/sales/presentation/screens/sales_screen.dart';
import '../../features/inventory/presentation/screens/inventory_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';

// ─── Shell Provider ───────────────────────────────────────────────────────────
final shellIndexProvider = StateProvider<int>((ref) => 0);

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;

  static const _tabs = [
    _TabMeta(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    _TabMeta(icon: Icons.inventory_2_rounded, label: 'Products'),
    _TabMeta(icon: Icons.sync_alt_rounded, label: 'Inventory'),
    _TabMeta(icon: Icons.point_of_sale_rounded, label: 'Sales'),
    _TabMeta(icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(keepPage: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    HapticFeedback.selectionClick();
    ref.read(shellIndexProvider.notifier).state = index;
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(shellIndexProvider);

    return Scaffold(
      backgroundColor: kBgPage,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          DashboardScreen(),
          ProductListScreen(),
          InventoryScreen(),
          SalesScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: index,
        tabs: _tabs,
        onTap: _onTabTapped,
      ),
      // Global FAB for adding products (visible on Products tab)
      floatingActionButton: index == 1
          ? FloatingActionButton.extended(
              heroTag: 'add_product',
              onPressed: () => context.push(RoutePaths.addProduct),
              backgroundColor: kPrimaryGreen,
              foregroundColor: Colors.white,
              elevation: 2,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : index == 3
              ? FloatingActionButton.extended(
                  heroTag: 'new_sale',
                  onPressed: () => context.push('/sales/new'),
                  backgroundColor: kInfoBlue,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  icon: const Icon(Icons.point_of_sale_rounded),
                  label: const Text('New Sale', style: TextStyle(fontWeight: FontWeight.w700)),
                )
              : null,
    );
  }
}

class _TabMeta {
  final IconData icon;
  final String label;
  const _TabMeta({required this.icon, required this.label});
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.currentIndex,
    required this.tabs,
    required this.onTap,
  });

  final int currentIndex;
  final List<_TabMeta> tabs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(tabs.length, (i) {
              final tab = tabs[i];
              final isActive = currentIndex == i;
              return GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: isActive ? 16 : 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? kPrimaryGreen.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(kRadiusCircle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tab.icon,
                        size: 22,
                        color: isActive ? kPrimaryGreen : kTextHint,
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 6),
                        Text(
                          tab.label,
                          style: const TextStyle(
                            color: kPrimaryGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
