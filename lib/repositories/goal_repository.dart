import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/services/hive_service.dart';

/// CRUD access to the savings goals box.
class GoalRepository {
  const GoalRepository();

  List<GoalModel> getAll() {
    final list = HiveService.goals.values.toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> upsert(GoalModel goal) => HiveService.goals.put(goal.id, goal);

  Future<void> delete(String id) => HiveService.goals.delete(id);
}
