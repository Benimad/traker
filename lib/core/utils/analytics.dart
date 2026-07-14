import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/models/transaction_model.dart';

/// Pure helper functions used by dashboard, reports and budgets.
class Analytics {
  Analytics._();

  static double sumIncome(Iterable<TransactionModel> list) =>
      list.where((t) => t.isIncome).fold(0, (s, t) => s + t.amount);

  static double sumExpense(Iterable<TransactionModel> list) =>
      list.where((t) => t.isExpense).fold(0, (s, t) => s + t.amount);

  static List<TransactionModel> inRange(
    Iterable<TransactionModel> list,
    DateTime start,
    DateTime end,
  ) {
    return list
        .where((t) => !t.date.isBefore(start) && !t.date.isAfter(end))
        .toList();
  }

  /// Expense totals per category id, largest first.
  static List<MapEntry<String, double>> expenseByCategory(
      Iterable<TransactionModel> list) {
    final totals = <String, double>{};
    for (final t in list.where((t) => t.isExpense)) {
      totals.update(t.categoryId, (v) => v + t.amount, ifAbsent: () => t.amount);
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  /// Income & expense totals for each of the last [months] calendar months
  /// (oldest first), used by the dashboard overview chart.
  static List<MonthlyTotals> monthlySeries(
      Iterable<TransactionModel> list, int months) {
    final now = DateTime.now();
    final result = <MonthlyTotals>[];
    for (int i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i);
      final inMonth = inRange(
          list, AppDateUtils.startOfMonth(month), AppDateUtils.endOfMonth(month));
      result.add(MonthlyTotals(
        month: month,
        income: sumIncome(inMonth),
        expense: sumExpense(inMonth),
      ));
    }
    return result;
  }

  /// Number of consecutive days (ending today or yesterday) on which at
  /// least one transaction was logged — the user's tracking streak.
  static int trackingStreak(Iterable<TransactionModel> list) {
    final days = list
        .map((t) => DateTime(t.date.year, t.date.month, t.date.day))
        .toSet();
    if (days.isEmpty) return 0;
    var cursor = DateTime.now();
    var cursorDay = DateTime(cursor.year, cursor.month, cursor.day);
    // A streak may still be alive if today has no entry yet.
    if (!days.contains(cursorDay)) {
      cursorDay = cursorDay.subtract(const Duration(days: 1));
      if (!days.contains(cursorDay)) return 0;
    }
    var streak = 0;
    while (days.contains(cursorDay)) {
      streak++;
      cursorDay = cursorDay.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

/// Income/expense totals for one calendar month.
class MonthlyTotals {
  final DateTime month;
  final double income;
  final double expense;

  const MonthlyTotals({
    required this.month,
    required this.income,
    required this.expense,
  });
}
