import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:ui';

import '../../../../core/providers/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../authentication/presentation/session_notifier.dart';
import '../../../inventory/presentation/screens/inventory_screen.dart';
import '../../../sales/presentation/screens/sales_screen.dart';
import '../../../workers/presentation/screens/workers_screen.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import 'dashboard_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _slideCtrl;

  static const _allTabs = [
    _TabItem(icon: Icons.grid_view_rounded,      activeIcon: Icons.grid_view_rounded,      label: 'Dashboard'),
    _TabItem(icon: Icons.inventory_2_outlined,   activeIcon: Icons.inventory_2_rounded,    label: 'Inventory'),
    _TabItem(icon: Icons.receipt_long_outlined,  activeIcon: Icons.receipt_long_rounded,   label: 'Sales'),
    _TabItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded,          label: 'Workers'),
    _TabItem(icon: Icons.settings_outlined,      activeIcon: Icons.settings_rounded,        label: 'Settings'),
  ];

  static const _allScreens = [
    DashboardScreen(),
    InventoryScreen(),
    SalesScreen(),
    WorkersScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  void _onTap(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    ref.read(tabIndexProvider.notifier).state = index;
    _slideCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // Listen for external tab switch requests (e.g. from Quick Actions)
    ref.listen<int>(tabIndexProvider, (prev, next) {
      if (next != _currentIndex) {
        setState(() => _currentIndex = next);
        _slideCtrl.forward(from: 0);
      }
    });

    final user = ref.watch(sessionNotifierProvider);
    final isOwnerOrManager = user?.role == 'owner' || user?.role == 'manager';

    // Owners and managers see all 5 tabs; staff should not reach this screen (router handles it)
    final tabs = isOwnerOrManager ? _allTabs : _allTabs.take(3).toList();
    final screens = isOwnerOrManager ? _allScreens : _allScreens.take(3).toList();

    // Clamp index in case tab count changes
    final safeIndex = _currentIndex.clamp(0, tabs.length - 1);
    if (safeIndex != _currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _currentIndex = safeIndex);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true, // Allows content to scroll behind floating nav
      body: IndexedStack(index: safeIndex, children: screens),
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: safeIndex,
        tabs: tabs,
        onTap: _onTap,
      ),
    );
  }
}

// ─── Floating Nav Bar ─────────────────────────────────────────
class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_TabItem> tabs;
  final ValueChanged<int> onTap;
  const _FloatingNavBar({required this.currentIndex, required this.tabs, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    
    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, bottomPadding > 0 ? bottomPadding : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Colors.white.withOpacity(0.9),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (i) {
                return _NavItem(
                  tab: tabs[i],
                  isActive: currentIndex == i,
                  onTap: () => onTap(i),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _TabItem tab;
  final bool isActive;
  final VoidCallback onTap;
  const _NavItem({required this.tab, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 12 : 8,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: Icon(
                isActive ? tab.activeIcon : tab.icon,
                key: ValueKey(isActive),
                size: 24,
                color: isActive ? AppColors.primary : const Color(0xFF8E8E93),
              ),
            ),
            ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                child: isActive
                    ? Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          tab.label,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _TabItem({required this.icon, required this.activeIcon, required this.label});
}
