import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/constants/app_routes.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/widgets/empty_state.dart';
import 'package:pocketflow/widgets/transaction_tile.dart';

/// Month calendar: each day shows spending markers; tapping a date lists
/// that day's transactions below.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _month = AppDateUtils.startOfMonth(DateTime.now());
  DateTime _selected = AppDateUtils.startOfDay(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);
    final currency = ref.watch(currencyProvider);
    final scheme = Theme.of(context).colorScheme;

    // Net amount per day for the displayed month.
    final dayTotals = <int, double>{};
    final dayHasData = <int>{};
    for (final t in Analytics.inRange(
      transactions,
      AppDateUtils.startOfMonth(_month),
      AppDateUtils.endOfMonth(_month),
    )) {
      dayTotals.update(t.date.day, (v) => v + t.signedAmount,
          ifAbsent: () => t.signedAmount);
      dayHasData.add(t.date.day);
    }

    final selectedDayTransactions = transactions
        .where((t) => AppDateUtils.isSameDay(t.date, _selected))
        .toList();
    final selectedIncome = Analytics.sumIncome(selectedDayTransactions);
    final selectedExpense = Analytics.sumExpense(selectedDayTransactions);

    final daysInMonth = AppDateUtils.daysInMonth(_month);
    final firstWeekday = _month.weekday; // 1 = Monday
    final leadingBlanks = firstWeekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'calendar_fab',
        onPressed: () => context.push(AppRoutes.addTransaction),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _month =
                            DateTime(_month.year, _month.month - 1)),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        AppDateUtils.monthFormat.format(_month),
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _month =
                            DateTime(_month.year, _month.month + 1)),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (final label in const [
                        'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'
                      ])
                        Expanded(
                          child: Center(
                            child: Text(
                              label,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (int row = 0; row < rows; row++)
                    Row(
                      children: [
                        for (int col = 0; col < 7; col++)
                          Expanded(
                            child: _dayCell(
                              row * 7 + col - leadingBlanks + 1,
                              daysInMonth,
                              dayTotals,
                              dayHasData,
                              scheme,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppDateUtils.relativeDayLabel(_selected),
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (selectedDayTransactions.isNotEmpty)
                  Text(
                    '+${CurrencyFormatter.compact(selectedIncome, currency)}'
                    '  −${CurrencyFormatter.compact(selectedExpense, currency)}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          Expanded(
            child: selectedDayTransactions.isEmpty
                ? const EmptyState(
                    icon: Icons.event_note_rounded,
                    title: 'Nothing on this day',
                    message: 'Tap a highlighted date to see its transactions.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: selectedDayTransactions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) => TransactionTile(
                      transaction: selectedDayTransactions[index],
                      onTap: () => context.push(AppRoutes.addTransaction,
                          extra: selectedDayTransactions[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(
    int day,
    int daysInMonth,
    Map<int, double> dayTotals,
    Set<int> dayHasData,
    ColorScheme scheme,
  ) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final date = DateTime(_month.year, _month.month, day);
    final isSelected = AppDateUtils.isSameDay(date, _selected);
    final isToday = AppDateUtils.isSameDay(date, DateTime.now());
    final net = dayTotals[day];

    return InkWell(
      onTap: () => setState(() => _selected = date),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected ? scheme.primary : null,
          borderRadius: BorderRadius.circular(12),
          border: isToday && !isSelected
              ? Border.all(color: scheme.primary)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected || isToday
                    ? FontWeight.w800
                    : FontWeight.w500,
                color: isSelected ? scheme.onPrimary : scheme.onSurface,
              ),
            ),
            if (dayHasData.contains(day))
              Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? scheme.onPrimary
                      : (net ?? 0) >= 0
                          ? AppColors.income
                          : AppColors.expense,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
