import 'package:hive_flutter/hive_flutter.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/models/hive_adapters.dart';
import 'package:pocketflow/models/transaction_model.dart';

/// Owns Hive initialization and box access. Everything is stored locally.
class HiveService {
  HiveService._();

  static late Box<TransactionModel> transactions;
  static late Box<CategoryModel> categories;
  static late Box<BudgetModel> budgets;
  static late Box<GoalModel> goals;
  static late Box<dynamic> settings;

  /// Initializes Hive, registers adapters, opens boxes and seeds defaults.
  static Future<void> init() async {
    await Hive.initFlutter();
    HiveAdapters.registerAdapters();

    transactions =
        await Hive.openBox<TransactionModel>(AppConstants.transactionsBox);
    categories =
        await Hive.openBox<CategoryModel>(AppConstants.categoriesBox);
    budgets = await Hive.openBox<BudgetModel>(AppConstants.budgetsBox);
    goals = await Hive.openBox<GoalModel>(AppConstants.goalsBox);
    settings = await Hive.openBox<dynamic>(AppConstants.settingsBox);

    await _seedDefaultCategories();
  }

  static Future<void> _seedDefaultCategories() async {
    if (categories.isEmpty) {
      for (final category in DefaultCategories.all) {
        await categories.put(category.id, category);
      }
    }
  }
}
