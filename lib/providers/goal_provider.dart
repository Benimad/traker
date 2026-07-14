import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/repositories/goal_repository.dart';
import 'package:uuid/uuid.dart';

/// Keeps savings goals in sync with Hive.
class GoalsNotifier extends StateNotifier<List<GoalModel>> {
  final GoalRepository _repo;

  GoalsNotifier(this._repo) : super(const []) {
    state = _repo.getAll();
  }

  Future<void> add({
    required String name,
    required double targetAmount,
    DateTime? deadline,
    required String iconKey,
    required int colorValue,
  }) async {
    final goal = GoalModel(
      id: const Uuid().v4(),
      name: name,
      targetAmount: targetAmount,
      deadline: deadline,
      iconKey: iconKey,
      colorValue: colorValue,
      createdAt: DateTime.now(),
    );
    await _repo.upsert(goal);
    state = _repo.getAll();
  }

  Future<void> update(GoalModel goal) async {
    await _repo.upsert(goal);
    state = _repo.getAll();
  }

  /// Adds (or with a negative [amount], removes) money from a goal.
  Future<void> addMoney(String goalId, double amount) async {
    final goal = state.firstWhere((g) => g.id == goalId);
    final updated = goal.copyWith(
      savedAmount: (goal.savedAmount + amount).clamp(0.0, double.infinity),
    );
    await _repo.upsert(updated);
    state = _repo.getAll();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  /// Re-reads from Hive (used after a backup restore).
  void reload() => state = _repo.getAll();
}

final goalRepositoryProvider =
    Provider<GoalRepository>((ref) => const GoalRepository());

final goalsProvider =
    StateNotifierProvider<GoalsNotifier, List<GoalModel>>((ref) {
  return GoalsNotifier(ref.watch(goalRepositoryProvider));
});

/// Total saved across all goals — the "Savings" dashboard figure.
final totalSavedProvider = Provider<double>((ref) =>
    ref.watch(goalsProvider).fold(0, (sum, g) => sum + g.savedAmount));
