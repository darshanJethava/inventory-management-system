import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../domain/worker_model.dart';
import '../../data/worker_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────
class WorkersState {
  final List<Worker> workers;
  final bool isLoading;
  final String? error;

  const WorkersState({
    this.workers = const [],
    this.isLoading = false,
    this.error,
  });

  WorkersState copyWith({List<Worker>? workers, bool? isLoading, String? error}) =>
      WorkersState(
        workers: workers ?? this.workers,
        isLoading: isLoading ?? this.isLoading,
        error: error,
      );
}

// ── Notifier ──────────────────────────────────────────────────────────────────
class WorkersNotifier extends StateNotifier<WorkersState> {
  final WorkerRepository _repo;

  WorkersNotifier(this._repo) : super(const WorkersState(isLoading: true)) {
    fetchWorkers();
  }

  Future<void> fetchWorkers() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final workers = await _repo.getWorkers();
      state = state.copyWith(workers: workers, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> addWorker(Map<String, dynamic> payload) async {
    final worker = await _repo.createWorker(payload);
    state = state.copyWith(workers: [worker, ...state.workers]);
  }

  Future<void> updateWorker(String id, Map<String, dynamic> payload) async {
    final updated = await _repo.updateWorker(id, payload);
    state = state.copyWith(
      workers: state.workers.map((w) => w.id == id ? updated : w).toList(),
    );
  }

  Future<void> deleteWorker(String id) async {
    await _repo.deleteWorker(id);
    state = state.copyWith(workers: state.workers.where((w) => w.id != id).toList());
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────
final workersProvider = StateNotifierProvider<WorkersNotifier, WorkersState>((ref) {
  final repo = ref.watch(workerRepositoryProvider);
  return WorkersNotifier(repo);
});
