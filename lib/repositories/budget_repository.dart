import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/services/hive_service.dart';

/// CRUD access to the budgets box.
class BudgetRepository {
  const BudgetRepository();

  List<BudgetModel> getAll() {
    final list = HiveService.budgets.values.toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> upsert(BudgetModel budget) =>
      HiveService.budgets.put(budget.id, budget);

  Future<void> delete(String id) => HiveService.budgets.delete(id);
}
