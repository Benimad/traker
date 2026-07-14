import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/repositories/budget_repository.dart';
import 'package:uuid/uuid.dart';

/// Keeps budgets in sync with Hive.
class BudgetsNotifier extends StateNotifier<List<BudgetModel>> {
  final BudgetRepository _repo;

  BudgetsNotifier(this._repo) : super(const []) {
    state = _repo.getAll();
  }

  Future<void> add({
    String? categoryId,
    required double amount,
    required BudgetPeriod period,
  }) async {
    final budget = BudgetModel(
      id: const Uuid().v4(),
      categoryId: categoryId,
      amount: amount,
      period: period,
      createdAt: DateTime.now(),
    );
    await _repo.upsert(budget);
    state = _repo.getAll();
  }

  Future<void> update(BudgetModel budget) async {
    await _repo.upsert(budget);
    state = _repo.getAll();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  /// Re-reads from Hive (used after a backup restore).
  void reload() => state = _repo.getAll();
}

final budgetRepositoryProvider =
    Provider<BudgetRepository>((ref) => const BudgetRepository());

final budgetsProvider =
    StateNotifierProvider<BudgetsNotifier, List<BudgetModel>>((ref) {
  return BudgetsNotifier(ref.watch(budgetRepositoryProvider));
});

/// A budget together with the amount spent in its current period.
class BudgetProgress {
  final BudgetModel budget;
  final double spent;

  const BudgetProgress({required this.budget, required this.spent});

  double get ratio =>
      budget.amount <= 0 ? 0 : (spent / budget.amount).clamp(0.0, 1.0);

  double get remaining =>
      (budget.amount - spent).clamp(0.0, double.infinity);

  bool get isOverBudget => spent > budget.amount;

  /// True once 80% of the budget is used — drives the alert styling.
  bool get isNearLimit => !isOverBudget && budget.amount > 0 && ratio >= 0.8;
}

/// Budget progress for the current day/week/month windows.
final budgetProgressProvider = Provider<List<BudgetProgress>>((ref) {
  final budgets = ref.watch(budgetsProvider);
  final transactions = ref.watch(transactionsProvider);
  final now = DateTime.now();

  return budgets.map((budget) {
    final (start, end) = switch (budget.period) {
      BudgetPeriod.daily => (
          AppDateUtils.startOfDay(now),
          AppDateUtils.endOfDay(now)
        ),
      BudgetPeriod.weekly => (
          AppDateUtils.startOfWeek(now),
          AppDateUtils.endOfWeek(now)
        ),
      BudgetPeriod.monthly => (
          AppDateUtils.startOfMonth(now),
          AppDateUtils.endOfMonth(now)
        ),
    };
    final inPeriod = Analytics.inRange(transactions, start, end)
        .where((t) => t.isExpense)
        .where((t) =>
            budget.categoryId == null || t.categoryId == budget.categoryId);
    final spent = inPeriod.fold<double>(0, (s, t) => s + t.amount);
    return BudgetProgress(budget: budget, spent: spent);
  }).toList();
});
