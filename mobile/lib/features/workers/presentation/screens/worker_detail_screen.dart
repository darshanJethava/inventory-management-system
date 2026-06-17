import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/worker_model.dart';
import '../providers/workers_provider.dart';
import 'add_worker_screen.dart';

final _workerSalesProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, id) {
  return ref.watch(workerRepositoryProvider).getWorkerSales(id);
});

class WorkerDetailScreen extends ConsumerWidget {
  final String workerId;
  const WorkerDetailScreen({super.key, required this.workerId});

  static const _roleColors = {
    'owner': Color(0xFFB8860B),
    'manager': Color(0xFF1565C0),
    'staff': Color(0xFF2E7D32),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workerAsync = ref.watch(_workerSalesProvider(workerId));
    final currencyFmt = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: workerAsync.when(
        loading: () => const Scaffold(body: LoadingWidget(message: 'Loading worker...')),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Worker')),
          body: ErrorStateWidget(
            message: e.toString().replaceAll('Exception: ', ''),
            onRetry: () => ref.invalidate(_workerSalesProvider(workerId)),
          ),
        ),
        data: (data) {
          final workerMap = data['worker'] as Map<String, dynamic>;
          final worker = Worker.fromJson(workerMap);
          final stats = data['stats'] as Map<String, dynamic>? ?? {};
          final sales = data['sales'] as List? ?? [];
          final role = worker.role.toLowerCase();
          final roleColor = _roleColors[role] ?? AppColors.textSecondary;
          final initials = _initials(worker.name);

          return CustomScrollView(
            slivers: [
              // ── App Bar with avatar ──────────────────────────────
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: roleColor,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AddWorkerScreen(workerToEdit: worker),
                      ),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [roleColor, roleColor.withOpacity(0.7)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 40),
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 28),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            worker.name,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              role.toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // ── Active Status Toggle ──────────────────
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  worker.isActive ? Icons.check_circle : Icons.cancel,
                                  color: worker.isActive ? Colors.greenAccent : Colors.redAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  worker.isActive ? 'Active' : 'Inactive',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  height: 24,
                                  child: Switch(
                                    value: worker.isActive,
                                    activeColor: Colors.greenAccent,
                                    inactiveThumbColor: Colors.redAccent,
                                    inactiveTrackColor: Colors.redAccent.withValues(alpha: 0.3),
                                    onChanged: (val) async {
                                      try {
                                        await ref.read(workersProvider.notifier).updateWorker(
                                              worker.id,
                                              {'isActive': val},
                                            );
                                        ref.invalidate(_workerSalesProvider(workerId));
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(val ? 'Worker activated' : 'Worker deactivated'),
                                              backgroundColor: AppColors.success,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Failed: ${e.toString().replaceAll("Exception: ", "")}'),
                                              backgroundColor: AppColors.error,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Stats row ───────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.receipt_long,
                              label: 'Total Sales',
                              value: '${stats['totalSales'] ?? 0}',
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.currency_rupee,
                              label: 'Revenue',
                              value: currencyFmt.format((stats['totalRevenue'] ?? 0).toDouble()),
                              color: AppColors.success,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.bar_chart,
                              label: 'Avg Order',
                              value: currencyFmt.format((stats['avgOrderValue'] ?? 0).toDouble()),
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ── Contact info ────────────────────────────────
                      AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CONTACT INFO',
                              style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 1),
                            ),
                            const SizedBox(height: 12),
                            _InfoRow(Icons.email_outlined, worker.email),
                            if (worker.phone != null) _InfoRow(Icons.phone_outlined, worker.phone!),
                            _InfoRow(Icons.calendar_today_outlined,
                                'Joined ${DateFormat('MMM dd, yyyy').format(worker.createdAt)}'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── Recent sales ────────────────────────────────
                      const Text(
                        'RECENT SALES',
                        style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 1),
                      ),
                      const SizedBox(height: 10),

                      if (sales.isEmpty)
                        const AppCard(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('No sales recorded yet', style: TextStyle(color: AppColors.textSecondary)),
                          ),
                        )
                      else
                        ...sales.take(10).map((sale) {
                          final saleMap = sale as Map<String, dynamic>;
                          final total = (saleMap['total'] as num?)?.toDouble() ?? 0;
                          final receipt = saleMap['receiptNumber'] as String? ?? '';
                          final dateStr = saleMap['createdAt'] as String? ?? '';
                          DateTime? date;
                          try { date = DateTime.parse(dateStr); } catch (_) {}

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppCard(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  const Icon(Icons.receipt, color: AppColors.primary, size: 20),
                                  AppSpacing.gapMd,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(receipt, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                        if (date != null)
                                          Text(
                                            DateFormat('MMM dd, yyyy').format(date.toLocal()),
                                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    currencyFmt.format(total),
                                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),

                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return 'W';
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.textPrimary, fontSize: 14))),
        ],
      ),
    );
  }
}
