import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/providers/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../authentication/presentation/session_notifier.dart';
import '../providers/dashboard_provider.dart';

final _currencyFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionNotifierProvider);
    final dashState = ref.watch(dashboardProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Soft gray background
      body: SafeArea(
        top: true,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.read(dashboardProvider.notifier).fetch(),
          child: dashState.when(
            loading: () => const LoadingWidget(message: 'Loading dashboard...'),
            error: (e, _) => ErrorStateWidget(
              message: e.toString().replaceAll('Exception: ', ''),
              onRetry: () => ref.read(dashboardProvider.notifier).fetch(),
            ),
            data: (data) => _DashboardContent(data: data, user: user, ref: ref),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final DashboardOverview data;
  final dynamic user;
  final WidgetRef ref;

  const _DashboardContent({required this.data, required this.user, required this.ref});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // ─── TOP SECTION: APP BAR & GREETING ────────────────────────────
        SliverToBoxAdapter(
          child: _HeaderSection(user: user, ref: ref),
        ),

        // ─── SUMMARY CARDS GRID ─────────────────────────────────────────
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15, // Decreased to make cards taller and prevent overflow
            ),
            delegate: SliverChildListDelegate([
              _MetricCard(
                title: 'Revenue',
                value: _currencyFmt.format(data.todaysSalesTotal),
                subtitle: 'Today\'s Earnings',
                icon: Icons.payments_rounded,
                color: const Color(0xFF00BFA5), // Green
              ),
              _MetricCard(
                title: 'Total Sales',
                value: '${data.todaysSalesCount}',
                subtitle: 'Today\'s Volume',
                icon: Icons.receipt_long_rounded,
                color: const Color(0xFF29B6F6), // Light Blue
              ),
              _MetricCard(
                title: 'Profit',
                value: _currencyFmt.format(data.monthlyProfit),
                subtitle: 'Estimated Monthly',
                icon: Icons.trending_up_rounded,
                color: const Color(0xFF8E24AA), // Purple
              ),
              _MetricCard(
                title: 'Total Stock',
                value: '${data.totalStock}',
                subtitle: _currencyFmt.format(data.inventoryValue),
                icon: Icons.inventory_2_rounded,
                color: const Color(0xFF1E88E5), // Blue
              ),
              _MetricCard(
                title: 'Products',
                value: '${data.totalProducts}',
                subtitle: 'Active Catalog',
                icon: Icons.category_rounded,
                color: const Color(0xFF3949AB), // Indigo
              ),
              _MetricCard(
                title: 'Alerts',
                value: '${data.lowStockCount}',
                subtitle: 'Low Stock Items',
                icon: Icons.warning_rounded,
                color: const Color(0xFFFF8F00), // Orange
                isAlert: data.lowStockCount > 0,
              ),
            ]),
          ),
        ),

        // ─── ANALYTICS SECTION ──────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: _AnalyticsCard(data: data),
          ),
        ),

        // ─── QUICK ACTIONS ─────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 96,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _ActionItem(icon: Icons.add_box_rounded, label: 'Add\nProduct', color: const Color(0xFF1E88E5), onTap: () => context.push('/products/add')),
                const SizedBox(width: 12),
                _ActionItem(icon: Icons.point_of_sale_rounded, label: 'New\nSale', color: const Color(0xFF00BFA5), onTap: () => context.push('/sales/new')),
                const SizedBox(width: 12),
                _ActionItem(icon: Icons.person_add_rounded, label: 'Add\nWorker', color: const Color(0xFF8E24AA), onTap: () => context.push('/workers/add')),
                const SizedBox(width: 12),
                // Switch to Inventory tab (index 1) instead of broken /inventory push
                _ActionItem(icon: Icons.inventory_rounded, label: 'Update\nStock', color: const Color(0xFFFF8F00), onTap: () {
                  ref.read(tabIndexProvider.notifier).state = 1;
                }),
              ],
            ),
          ),
        ),

        // ─── RECENT ACTIVITY ───────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Sales',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1C1C1E)),
                ),
                InkWell(
                  onTap: () => context.push('/sales'),
                  child: const Text(
                    'View All',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
          sliver: data.recentSales.isEmpty
              ? const SliverToBoxAdapter(
                  child: EmptyStateWidget(
                    icon: Icons.receipt_long_rounded,
                    title: 'No sales yet',
                    subtitle: 'Sales recorded today will appear here.',
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _RecentSaleTile(sale: data.recentSales[index]),
                    ),
                    childCount: data.recentSales.length,
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── WIDGETS ────────────────────────────────────────────────────────

class _HeaderSection extends StatelessWidget {
  final dynamic user;
  final WidgetRef ref;
  const _HeaderSection({required this.user, required this.ref});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Row(
              children: [
                // Brand logo
                const AppLogo(size: 40, withShadow: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                        style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_greeting()}, ${user?.firstName ?? ''}',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1C1C1E), letterSpacing: -0.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF1C1C1E)),
                  onPressed: () {},
                  tooltip: 'Notifications',
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _showUserProfileSheet(context, user),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      (user?.firstName.isNotEmpty == true ? user!.firstName[0] : 'U').toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isAlert;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.isAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
        border: isAlert ? Border.all(color: color.withOpacity(0.3), width: 1.5) : null,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              if (isAlert)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1C1C1E), letterSpacing: -0.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF8E8E93)),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '• $subtitle',
                      style: const TextStyle(fontSize: 10, color: Color(0xFFC7C7CC)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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

class _AnalyticsCard extends StatelessWidget {
  final DashboardOverview data;
  const _AnalyticsCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1A1A1C), AppColors.primary.withOpacity(0.9)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Abstract Background elements
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Monthly Performance', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.arrow_upward_rounded, color: Colors.greenAccent, size: 12),
                            const SizedBox(width: 4),
                            Text('${data.monthlySalesCount} Sales', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _currencyFmt.format(data.monthlyRevenue),
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -1),
                  ),
                  const SizedBox(height: 20),
                  // Simple mock chart area (Visual only)
                  SizedBox(
                    height: 40,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (index) {
                        final heights = [0.4, 0.6, 0.5, 0.8, 0.3, 0.7, 0.9];
                        final isLast = index == 6;
                        return Container(
                          width: 8,
                          height: 40 * heights[index],
                          decoration: BoxDecoration(
                            color: isLast ? Colors.greenAccent : Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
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

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionItem({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF1C1C1E), height: 1.1),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentSaleTile extends StatelessWidget {
  final RecentSaleSummary sale;
  const _RecentSaleTile({required this.sale});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F2F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.receipt_rounded, color: Color(0xFF8E8E93), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale.receiptNumber,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF1C1C1E)),
                ),
                const SizedBox(height: 2),
                Text(
                  '${sale.itemCount} items • ${sale.paymentMethod.toUpperCase()}',
                  style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _currencyFmt.format(sale.total),
                style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF00BFA5), fontSize: 14),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Color(0xFF34C759), size: 10),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('h:mm a').format(sale.createdAt.toLocal()),
                    style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 11),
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

// ─── User Profile Bottom Sheet ────────────────────────────────────────────────
void _showUserProfileSheet(BuildContext context, dynamic user) {
  if (user == null) return;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _UserProfileSheet(user: user),
  );
}

class _UserProfileSheet extends StatelessWidget {
  final dynamic user;
  const _UserProfileSheet({required this.user});

  @override
  Widget build(BuildContext context) {
    final initial = (user?.firstName?.isNotEmpty == true ? user!.firstName[0] : 'U').toUpperCase();
    final fullName = '${user?.firstName ?? ''} ${user?.lastName ?? ''}'.trim();
    final roleLabel = _roleBadge(user?.role ?? 'unknown');

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──────────────────────────────────────────
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE0E0E0), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 24),

          // ── Avatar + name ────────────────────────────────────────
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Center(
              child: Text(initial, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 30)),
            ),
          ),
          const SizedBox(height: 12),
          Text(fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1C1C1E))),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: roleLabel.$2.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(roleLabel.$1, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: roleLabel.$2)),
          ),
          const SizedBox(height: 24),

          // ── Info rows ────────────────────────────────────────────
          _InfoRow(icon: Icons.email_outlined, label: 'Email', value: user?.email ?? '—'),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          _InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: user?.phone ?? 'Not set'),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          _InfoRow(icon: Icons.business_outlined, label: 'Business ID', value: _shortId(user?.businessId ?? '')),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          _InfoRow(
            icon: user?.isActive == true ? Icons.check_circle_outline : Icons.cancel_outlined,
            label: 'Status',
            value: user?.isActive == true ? 'Active' : 'Inactive',
            valueColor: user?.isActive == true ? const Color(0xFF00C853) : const Color(0xFFD32F2F),
          ),
          const SizedBox(height: 24),

          // ── Close button ─────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  (String, Color) _roleBadge(String role) {
    switch (role) {
      case 'owner':   return ('Owner', const Color(0xFF6200EA));
      case 'manager': return ('Manager', const Color(0xFF0288D1));
      case 'staff':   return ('Staff', const Color(0xFF00897B));
      default:        return (role, const Color(0xFF757575));
    }
  }

  String _shortId(String id) => id.length > 12 ? '${id.substring(0, 8)}…' : id;
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow({required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF9E9E9E)),
          const SizedBox(width: 14),
          Text(label, style: const TextStyle(fontSize: 14, color: Color(0xFF757575))),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor ?? const Color(0xFF1C1C1E),
            ),
          ),
        ],
      ),
    );
  }
}
