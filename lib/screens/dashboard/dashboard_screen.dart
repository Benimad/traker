import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/constants/app_routes.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/providers/goal_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/widgets/banner_ad_widget.dart';
import 'package:pocketflow/widgets/charts/income_expense_bar_chart.dart';
import 'package:pocketflow/widgets/empty_state.dart';
import 'package:pocketflow/widgets/section_header.dart';
import 'package:pocketflow/widgets/transaction_tile.dart';

/// Home tab: balance, monthly overview chart, goals and recent activity.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(dashboardStatsProvider);
    final totalSaved = ref.watch(totalSavedProvider);
    final transactions = ref.watch(transactionsProvider);
    final currency = ref.watch(currencyProvider);
    final recent = transactions.take(5).toList();

    final now = DateTime.now();
    final todayExpense = Analytics.sumExpense(Analytics.inRange(
      transactions,
      AppDateUtils.startOfDay(now),
      AppDateUtils.endOfDay(now),
    ));
    final avgDailyExpense = stats.monthExpense / now.day;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'dashboard_fab',
        onPressed: () => context.push(AppRoutes.addTransaction),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Quick Add'),
      ),
      // The banner lives in the bottomNavigationBar slot so the FAB and
      // list content can never overlap the ad (AdMob policy).
      bottomNavigationBar: const BannerAdWidget(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  _Header(streak: stats.streak),
                  const SizedBox(height: 16),
                  _BalanceCard(
                    balance: stats.totalBalance,
                    monthIncome: stats.monthIncome,
                    monthExpense: stats.monthExpense,
                    currency: currency,
                  ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.08),
                  const SizedBox(height: 16),
                  const _QuickActions()
                      .animate()
                      .fadeIn(delay: 100.ms, duration: 350.ms)
                      .slideY(begin: 0.08),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStatCard(
                          icon: Icons.savings_rounded,
                          iconColor: AppColors.accent,
                          label: 'Savings',
                          value: CurrencyFormatter.format(totalSaved, currency),
                          onTap: () => context.push(AppRoutes.goals),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MiniStatCard(
                          icon: Icons.calendar_month_rounded,
                          iconColor: AppColors.info,
                          label: 'Calendar',
                          value: DateFormat('d MMMM').format(DateTime.now()),
                          onTap: () => context.push(AppRoutes.calendar),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Monthly Overview'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                      child: Column(
                        children: [
                          IncomeExpenseBarChart(
                            entries: [
                              for (final m in stats.overview)
                                BarGroupEntry(
                                  label: AppDateUtils.shortMonthFormat
                                      .format(m.month),
                                  income: m.income,
                                  expense: m.expense,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const _ChartLegend(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _InsightCard(
                    todayExpense: todayExpense,
                    avgDailyExpense: avgDailyExpense,
                    currency: currency,
                  ),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Recent Transactions',
                    actionLabel: recent.isEmpty ? null : 'See all',
                    onAction: () => context.go(AppRoutes.transactions),
                  ),
                  if (recent.isEmpty)
                    EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'No transactions yet',
                      message: 'Start tracking your finances today!',
                      actionLabel: 'Add Transaction',
                      onAction: () => context.push(AppRoutes.addTransaction),
                    )
                  else
                    ...recent.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TransactionTile(
                          transaction: t,
                          onTap: () =>
                              context.push(AppRoutes.addTransaction, extra: t),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int streak;

  const _Header({required this.streak});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
            ? 'Good afternoon'
            : 'Good evening';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            Text(
              'PocketFlow',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        if (streak > 1)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department_rounded,
                    color: AppColors.accent, size: 18),
                const SizedBox(width: 4),
                Text(
                  '$streak day streak',
                  style: const TextStyle(
                    color: AppColors.accentDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final double balance;
  final double monthIncome;
  final double monthExpense;
  final String currency;

  const _BalanceCard({
    required this.balance,
    required this.monthIncome,
    required this.monthExpense,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.tertiary],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Balance',
            style: TextStyle(
              color: scheme.onPrimary.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          // Count-up animation for the headline figure.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: balance),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              CurrencyFormatter.format(value, currency),
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _flowChip(
                context,
                icon: Icons.arrow_downward_rounded,
                label: 'Income',
                value: CurrencyFormatter.format(monthIncome, currency),
              ),
              const SizedBox(width: 12),
              _flowChip(
                context,
                icon: Icons.arrow_upward_rounded,
                label: 'Expenses',
                value: CurrencyFormatter.format(monthExpense, currency),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _flowChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              child: Icon(icon, size: 16, color: onPrimary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: onPrimary.withValues(alpha: 0.8),
                      fontSize: 10.5,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: onPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4-tile quick action grid: Add Expense, Add Income, Budget, Reports.
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _QuickActionTile(
          icon: Icons.remove_circle_rounded,
          color: AppColors.expense,
          label: 'Expense',
          onTap: () =>
              context.push('${AppRoutes.addTransaction}?type=expense'),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          icon: Icons.add_circle_rounded,
          color: AppColors.income,
          label: 'Income',
          onTap: () =>
              context.push('${AppRoutes.addTransaction}?type=income'),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          icon: Icons.track_changes_rounded,
          color: AppColors.accent,
          label: 'Budget',
          onTap: () => context.go(AppRoutes.budget),
        ),
        const SizedBox(width: 10),
        _QuickActionTile(
          icon: Icons.insights_rounded,
          color: AppColors.secondary,
          label: 'Reports',
          onTap: () => context.go(AppRoutes.reports),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Daily spending insight: today's spend vs this month's daily average.
class _InsightCard extends StatelessWidget {
  final double todayExpense;
  final double avgDailyExpense;
  final String currency;

  const _InsightCard({
    required this.todayExpense,
    required this.avgDailyExpense,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final String message;
    final IconData icon;
    final Color color;

    if (todayExpense == 0) {
      message = 'No spending yet today — keep it up!';
      icon = Icons.emoji_events_rounded;
      color = AppColors.success;
    } else if (avgDailyExpense <= 0 || todayExpense <= avgDailyExpense) {
      message =
          "You've spent ${CurrencyFormatter.format(todayExpense, currency)} today — at or below your daily average.";
      icon = Icons.thumb_up_alt_rounded;
      color = AppColors.success;
    } else {
      final over =
          ((todayExpense - avgDailyExpense) / avgDailyExpense * 100).round();
      message =
          "You've spent ${CurrencyFormatter.format(todayExpense, currency)} today — $over% above your daily average.";
      icon = Icons.trending_up_rounded;
      color = AppColors.warning;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _MiniStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartLegend extends StatelessWidget {
  const _ChartLegend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        item(AppColors.income, 'Income'),
        const SizedBox(width: 20),
        item(AppColors.expense, 'Expenses'),
      ],
    );
  }
}
