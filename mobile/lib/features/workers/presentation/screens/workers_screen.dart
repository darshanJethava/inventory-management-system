import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_widgets.dart';
import '../../domain/worker_model.dart';
import '../providers/workers_provider.dart';
import 'add_worker_screen.dart';
import 'worker_detail_screen.dart';

class WorkersScreen extends ConsumerWidget {
  const WorkersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workersProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Workers'),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Refresh',
            onPressed: () => ref.read(workersProvider.notifier).fetchWorkers(),
          ),
          AppSpacing.gapSm,
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AddWorkerScreen()),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Worker', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Builder(builder: (_) {
        if (state.isLoading) return const LoadingWidget(message: 'Loading workers...');
        if (state.error != null) {
          return ErrorStateWidget(
            message: state.error!,
            onRetry: () => ref.read(workersProvider.notifier).fetchWorkers(),
          );
        }
        if (state.workers.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.people_outline,
            title: 'No Workers Yet',
            subtitle: 'Add your first worker using the button below.',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: state.workers.length,
          itemBuilder: (ctx, i) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _WorkerCard(
              worker: state.workers[i],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => WorkerDetailScreen(workerId: state.workers[i].id)),
              ),
              onDelete: () => _confirmDelete(context, ref, state.workers[i]),
            ),
          ),
        );
      }),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Worker worker) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Worker'),
        content: Text('Are you sure you want to remove ${worker.name}?\nThis cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref.read(workersProvider.notifier).deleteWorker(worker.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${worker.name} removed'), backgroundColor: AppColors.success),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────
// Worker Card
// ─────────────────────────────────────────────────────────────
class _WorkerCard extends StatelessWidget {
  final Worker worker;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _WorkerCard({required this.worker, required this.onTap, required this.onDelete});

  static const _roleColors = {
    'owner': Color(0xFFB8860B),
    'manager': Color(0xFF1565C0),
    'staff': Color(0xFF2E7D32),
  };

  static const _roleBgs = {
    'owner': Color(0xFFFFF8E1),
    'manager': Color(0xFFE3F2FD),
    'staff': Color(0xFFE8F5E9),
  };

  @override
  Widget build(BuildContext context) {
    final role = worker.role.toLowerCase();
    final roleColor = _roleColors[role] ?? AppColors.textSecondary;
    final roleBg = _roleBgs[role] ?? AppColors.background;
    final initials = _initials(worker.name);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [roleColor.withOpacity(0.8), roleColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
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
                    worker.name,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    worker.email,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (worker.phone != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.phone, size: 12, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(worker.phone!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: roleBg, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      role.toUpperCase(),
                      style: TextStyle(color: roleColor, fontWeight: FontWeight.w800, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            // Actions
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  onPressed: onTap,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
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
