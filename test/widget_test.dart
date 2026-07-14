import 'package:flutter_test/flutter_test.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/models/transaction_model.dart';

TransactionModel _tx({
  required double amount,
  required TransactionType type,
  DateTime? date,
}) {
  return TransactionModel(
    id: '${type.name}-$amount-${date ?? DateTime.now()}',
    title: 'Test',
    amount: amount,
    type: type,
    categoryId: 'food',
    date: date ?? DateTime.now(),
    createdAt: DateTime.now(),
  );
}

void main() {
  group('Analytics', () {
    test('sums income and expense separately', () {
      final list = [
        _tx(amount: 100, type: TransactionType.income),
        _tx(amount: 40, type: TransactionType.expense),
        _tx(amount: 60, type: TransactionType.expense),
      ];
      expect(Analytics.sumIncome(list), 100);
      expect(Analytics.sumExpense(list), 100);
    });

    test('groups expenses by category, largest first', () {
      final list = [
        _tx(amount: 10, type: TransactionType.expense),
        _tx(amount: 30, type: TransactionType.expense),
        _tx(amount: 500, type: TransactionType.income),
      ];
      final grouped = Analytics.expenseByCategory(list);
      expect(grouped.single.key, 'food');
      expect(grouped.single.value, 40);
    });

    test('inRange respects boundaries', () {
      final inside = _tx(
        amount: 5,
        type: TransactionType.expense,
        date: DateTime(2026, 7, 10),
      );
      final outside = _tx(
        amount: 7,
        type: TransactionType.expense,
        date: DateTime(2026, 8, 1),
      );
      final result = Analytics.inRange(
        [inside, outside],
        DateTime(2026, 7, 1),
        DateTime(2026, 7, 31, 23, 59, 59),
      );
      expect(result, [inside]);
    });
  });
}
