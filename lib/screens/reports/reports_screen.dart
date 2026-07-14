import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/services/ad_service.dart';
import 'package:pocketflow/services/export_service.dart';
import 'package:pocketflow/widgets/category_icon.dart';
import 'package:pocketflow/widgets/charts/expense_pie_chart.dart';
import 'package:pocketflow/widgets/charts/income_expense_bar_chart.dart';
import 'package:pocketflow/widgets/charts/trend_line_chart.dart';
import 'package:pocketflow/widgets/empty_state.dart';
import 'package:pocketflow/widgets/section_header.dart';

enum ReportPeriod { daily, weekly, monthly, yearly }

extension _ReportPeriodLabel on ReportPeriod {
  String get label => switch (this) {
        ReportPeriod.daily => 'Day',
        ReportPeriod.weekly => 'Week',
        ReportPeriod.monthly => 'Month',
        ReportPeriod.yearly => 'Year',
      };
}

/// Reports tab: daily/weekly/monthly/yearly analysis with pie, bar and
/// line charts plus PDF/CSV export.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime _anchor = DateTime.now();

  (DateTime, DateTime) get _range => switch (_period) {
        ReportPeriod.daily => (
            AppDateUtils.startOfDay(_anchor),
            AppDateUtils.endOfDay(_anchor)
          ),
        ReportPeriod.weekly => (
            AppDateUtils.startOfWeek(_anchor),
            AppDateUtils.endOfWeek(_anchor)
          ),
        ReportPeriod.monthly => (
            AppDateUtils.startOfMonth(_anchor),
            AppDateUtils.endOfMonth(_anchor)
          ),
        ReportPeriod.yearly => (
            AppDateUtils.startOfYear(_anchor),
            AppDateUtils.endOfYear(_anchor)
          ),
      };

  String get _rangeLabel => switch (_period) {
        ReportPeriod.daily => AppDateUtils.dayFormat.format(_anchor),
        ReportPeriod.weekly =>
          '${AppDateUtils.shortDayFormat.format(_range.$1)} – ${AppDateUtils.shortDayFormat.format(_range.$2)}',
        ReportPeriod.monthly => AppDateUtils.monthFormat.format(_anchor),
        ReportPeriod.yearly => DateFormat('yyyy').format(_anchor),
      };

  void _shift(int direction) {
    setState(() {
      _anchor = switch (_period) {
        ReportPeriod.daily => _anchor.add(Duration(days: direction)),
        ReportPeriod.weekly => _anchor.add(Duration(days: 7 * direction)),
        ReportPeriod.monthly =>
          DateTime(_anchor.year, _anchor.month + direction, 1),
        ReportPeriod.yearly => DateTime(_anchor.year + direction, 1, 1),
      };
    });
  }

  /// Buckets for the bar/line charts, depending on the active period.
  List<BarGroupEntry> _buckets(List<TransactionModel> inRange) {
    final (start, _) = _range;
    switch (_period) {
      case ReportPeriod.daily:
        // Last 7 days ending on the anchor for context.
        return [
          for (int i = 6; i >= 0; i--)
            _bucketFor(
              AppDateUtils.startOfDay(_anchor).subtract(Duration(days: i)),
              const Duration(days: 1),
              DateFormat('E'),
            ),
        ];
      case ReportPeriod.weekly:
        return [
          for (int i = 0; i < 7; i++)
            _bucketFor(
              start.add(Duration(days: i)),
              const Duration(days: 1),
              DateFormat('E'),
            ),
        ];
      case ReportPeriod.monthly:
        final days = AppDateUtils.daysInMonth(_anchor);
        final weeks = (days / 7).ceil();
        return [
          for (int w = 0; w < weeks; w++)
            () {
              final bucketStart = start.add(Duration(days: w * 7));
              final bucketDays =
                  (w == weeks - 1) ? days - w * 7 : 7;
              final entry = _bucketFor(
                  bucketStart, Duration(days: bucketDays), null);
              return BarGroupEntry(
                label: 'W${w + 1}',
                income: entry.income,
                expense: entry.expense,
              );
            }(),
        ];
      case ReportPeriod.yearly:
        return [
          for (int m = 1; m <= 12; m++)
            () {
              final monthStart = DateTime(_anchor.year, m, 1);
              final monthEnd = AppDateUtils.endOfMonth(monthStart);
              final transactions = ref.read(transactionsProvider);
              final inMonth =
                  Analytics.inRange(transactions, monthStart, monthEnd);
              return BarGroupEntry(
                label: DateFormat('MMM').format(monthStart).substring(0, 1),
                income: Analytics.sumIncome(inMonth),
                expense: Analytics.sumExpense(inMonth),
              );
            }(),
        ];
    }
  }

  BarGroupEntry _bucketFor(
      DateTime bucketStart, Duration length, DateFormat? labelFormat) {
    final transactions = ref.read(transactionsProvider);
    final bucketEnd =
        bucketStart.add(length).subtract(const Duration(milliseconds: 1));
    final inBucket = Analytics.inRange(transactions, bucketStart, bucketEnd);
    return BarGroupEntry(
      label: labelFormat?.format(bucketStart) ?? '',
      income: Analytics.sumIncome(inBucket),
      expense: Analytics.sumExpense(inBucket),
    );
  }

  Future<void> _export(bool asPdf) async {
    final (start, end) = _range;
    final transactions =
        Analytics.inRange(ref.read(transactionsProvider), start, end);
    if (transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to export for this period.')),
      );
      return;
    }

    final settings = ref.read(settingsProvider);
    final needsAd = settings.exportCount >= AppConstants.freeExportLimit &&
        AdService.isSupported;

    if (needsAd) {
      final watch = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Unlock export'),
          content: Text(
              'You have used your ${AppConstants.freeExportLimit} free exports. '
              'Watch a short ad to export this report.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Watch Ad'),
            ),
          ],
        ),
      );
      if (watch != true) return;
      final shown = AdService.instance.showRewarded(
        onReward: () => _performExport(asPdf, transactions),
      );
      if (!shown) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Ad not ready yet — please try again in a moment.')),
          );
        }
      }
      return;
    }

    await _performExport(asPdf, transactions);
  }

  Future<void> _performExport(
      bool asPdf, List<TransactionModel> transactions) async {
    final categories = ref.read(categoriesByIdProvider);
    final currency = ref.read(currencyProvider);
    await ref.read(settingsProvider.notifier).incrementExportCount();
    if (asPdf) {
      await ExportService.instance.sharePdf(
        periodLabel: _rangeLabel,
        transactions: transactions,
        categories: categories,
        currencyCode: currency,
      );
    } else {
      await ExportService.instance.shareCsv(transactions, categories);
    }
    AdService.instance.recordAction();
  }

  @override
  Widget build(BuildContext context) {
    final allTransactions = ref.watch(transactionsProvider);
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(categoriesByIdProvider);
    final (start, end) = _range;
    final inRange = Analytics.inRange(allTransactions, start, end);
    final income = Analytics.sumIncome(inRange);
    final expense = Analytics.sumExpense(inRange);
    final byCategory = Analytics.expenseByCategory(inRange);
    final buckets = _buckets(inRange);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Export',
            icon: const Icon(Icons.ios_share_rounded),
            onSelected: (value) => _export(value == 'pdf'),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'pdf',
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf_rounded),
                  title: Text('Export PDF'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'csv',
                child: ListTile(
                  leading: Icon(Icons.table_chart_rounded),
                  title: Text('Export CSV'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          SegmentedButton<ReportPeriod>(
            segments: [
              for (final p in ReportPeriod.values)
                ButtonSegment(value: p, label: Text(p.label)),
            ],
            selected: {_period},
            onSelectionChanged: (selection) =>
                setState(() => _period = selection.first),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                _rangeLabel,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              IconButton(
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _SummaryCard(
                label: 'Income',
                value: CurrencyFormatter.format(income, currency),
                color: AppColors.income,
                icon: Icons.arrow_downward_rounded,
              ),
              const SizedBox(width: 10),
              _SummaryCard(
                label: 'Expenses',
                value: CurrencyFormatter.format(expense, currency),
                color: AppColors.expense,
                icon: Icons.arrow_upward_rounded,
              ),
              const SizedBox(width: 10),
              _SummaryCard(
                label: 'Net',
                value: CurrencyFormatter.format(income - expense, currency),
                color: AppColors.info,
                icon: Icons.account_balance_rounded,
              ),
            ],
          ),
          if (inRange.isEmpty) ...[
            const SizedBox(height: 40),
            const EmptyState(
              icon: Icons.insights_rounded,
              title: 'No data for this period',
              message:
                  'Add a few transactions and your charts will come alive.',
            ),
          ] else ...[
            const SizedBox(height: 20),
            if (byCategory.isNotEmpty) ...[
              const SectionHeader(title: 'Spending by Category'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ExpensePieChart(
                    data: byCategory,
                    categories: categories,
                    currencyCode: currency,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            const SectionHeader(title: 'Income vs Expense'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: IncomeExpenseBarChart(entries: buckets),
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Spending Trend'),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: TrendLineChart(
                  values: [for (final b in buckets) b.expense],
                  labels: [for (final b in buckets) b.label],
                  color: AppColors.expense,
                ),
              ),
            ),
            if (byCategory.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionHeader(title: 'Category Analysis'),
              Card(
                child: Column(
                  children: [
                    for (final entry in byCategory)
                      _CategoryAnalysisTile(
                        categoryId: entry.key,
                        amount: entry.value,
                        share: expense == 0 ? 0 : entry.value / expense,
                        count: inRange
                            .where((t) =>
                                t.isExpense && t.categoryId == entry.key)
                            .length,
                        currency: currency,
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryAnalysisTile extends ConsumerWidget {
  final String categoryId;
  final double amount;
  final double share;
  final int count;
  final String currency;

  const _CategoryAnalysisTile({
    required this.categoryId,
    required this.amount,
    required this.share,
    required this.count,
    required this.currency,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(categoriesByIdProvider)[categoryId];
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CategoryIcon(category: category, size: 40),
      title: Text(
        category?.name ?? 'Other',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: share,
            minHeight: 6,
            backgroundColor: scheme.surfaceContainerHighest,
            color: category?.color ?? scheme.primary,
          ),
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            CurrencyFormatter.format(amount, currency),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            '${(share * 100).toStringAsFixed(1)}% · $count ${count == 1 ? 'txn' : 'txns'}',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
