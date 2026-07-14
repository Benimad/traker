import 'package:hive/hive.dart';
import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/models/transaction_model.dart';

/// Registers every Hive [TypeAdapter] exactly once.
class HiveAdapters {
  HiveAdapters._();

  static void registerAdapters() {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(TransactionModelAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(CategoryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(BudgetModelAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(GoalModelAdapter());
    }
  }
}
