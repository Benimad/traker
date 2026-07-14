import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/providers/budget_provider.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/services/ad_service.dart';
import 'package:pocketflow/widgets/empty_state.dart';

/// Budget planner: daily / weekly / monthly budgets with live progress.
class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  BudgetPeriod _period = BudgetPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    final allProgress = ref.watch(budgetProgressProvider);
    final progress =
        allProgress.where((p) => p.budget.period == _period).toList();
    final currency = ref.watch(currencyProvider);
    final categories = ref.watch(categoriesByIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Budget Planner')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budget_fab',
        onPressed: () => _showAddBudgetSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Set Budget'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<BudgetPeriod>(
              segments: [
                for (final period in BudgetPeriod.values)
                  ButtonSegment(value: period, label: Text(period.label)),
              ],
              selected: {_period},
              onSelectionChanged: (selection) =>
                  setState(() => _period = selection.first),
            ),
          ),
          Expanded(
            child: progress.isEmpty
                ? EmptyState(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'No ${_period.label.toLowerCase()} budgets',
                    message:
                        'Set a spending limit and PocketFlow will track it for you.',
                    actionLabel: 'Set Budget',
                    onAction: () => _showAddBudgetSheet(context),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: progress.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _BudgetCard(
                      progress: progress[index],
                      category: progress[index].budget.categoryId == null
                          ? null
                          : categories[progress[index].budget.categoryId],
                      currency: currency,
                      onDelete: () => ref
                          .read(budgetsProvider.notifier)
                          .delete(progress[index].budget.id),
                      onEdit: () => _showAddBudgetSheet(context,
                          existing: progress[index].budget),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddBudgetSheet(BuildContext context,
      {BudgetModel? existing}) async {
    final amountController = TextEditingController(
        text: existing == null ? '' : existing.amount.toStringAsFixed(2));
    var period = existing?.period ?? _period;
    String? categoryId = existing?.categoryId;
    final expenseCategories = ref.read(expenseCategoriesProvider);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 4,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 28,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing == null ? 'Set Budget' : 'Edit Budget',
                    style: Theme.of(sheetContext)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Budget amount',
                      prefixIcon: Icon(Icons.payments_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<BudgetPeriod>(
                    segments: [
                      for (final p in BudgetPeriod.values)
                        ButtonSegment(value: p, label: Text(p.label)),
                    ],
                    selected: {period},
                    onSelectionChanged: existing != null
                        ? null
                        : (selection) =>
                            setSheetState(() => period = selection.first),
                  ),
                  const SizedBox(height: 16),
                  const Text('Applies to',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 96,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            avatar: const Icon(Icons.all_inclusive_rounded,
                                size: 16),
                            label: const Text('All spending'),
                            selected: categoryId == null,
                            onSelected: existing != null
                                ? null
                                : (_) =>
                                    setSheetState(() => categoryId = null),
                          ),
                          for (final category in expenseCategories)
                            ChoiceChip(
                              avatar: Icon(category.icon,
                                  size: 16, color: category.color),
                              label: Text(category.name),
                              selected: categoryId == category.id,
                              onSelected: existing != null
                                  ? null
                                  : (_) => setSheetState(
                                      () => categoryId = category.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final amount = double.tryParse(
                            amountController.text.replaceAll(',', '.'));
                        if (amount == null || amount <= 0) return;
                        final notifier = ref.read(budgetsProvider.notifier);
                        if (existing == null) {
                          await notifier.add(
                            categoryId: categoryId,
                            amount: amount,
                            period: period,
                          );
                          AdService.instance.recordAction();
                        } else {
                          await notifier
                              .update(existing.copyWith(amount: amount));
                        }
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child:
                          Text(existing == null ? 'Save Budget' : 'Update'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    // Deferred: the sheet's exit animation may still reference the field.
    Future.delayed(const Duration(seconds: 1), amountController.dispose);
  }
}

/// Animated circular progress ring with the category icon in the center.
class _ProgressRing extends StatelessWidget {
  final double ratio;
  final Color color;
  final IconData icon;

  const _ProgressRing({
    required this.ratio,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                color: color,
              ),
            ),
            Icon(icon, size: 20, color: color),
          ],
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final BudgetProgress progress;
  final CategoryModel? category;
  final String currency;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _BudgetCard({
    required this.progress,
    required this.category,
    required this.currency,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final barColor = progress.isOverBudget
        ? AppColors.error
        : progress.isNearLimit
            ? AppColors.warning
            : (category?.color ?? scheme.primary);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ProgressRing(
                  ratio: progress.ratio,
                  color: barColor,
                  icon: category?.icon ?? Icons.all_inclusive_rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category?.name ?? 'All spending',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${progress.budget.period.label} budget',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) =>
                      value == 'edit' ? onEdit() : onDelete(),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress.ratio,
                minHeight: 10,
                backgroundColor: scheme.surfaceContainerHighest,
                color: barColor,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${CurrencyFormatter.format(progress.spent, currency)} of '
                  '${CurrencyFormatter.format(progress.budget.amount, currency)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  progress.isOverBudget
                      ? 'Over by ${CurrencyFormatter.format(progress.spent - progress.budget.amount, currency)}'
                      : '${CurrencyFormatter.format(progress.remaining, currency)} left',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: barColor,
                  ),
                ),
              ],
            ),
            if (progress.isOverBudget || progress.isNearLimit) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    progress.isOverBudget
                        ? Icons.error_rounded
                        : Icons.warning_amber_rounded,
                    size: 16,
                    color: barColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      progress.isOverBudget
                          ? 'Budget exceeded — time to slow down.'
                          : 'Heads up: over 80% of this budget is used.',
                      style: TextStyle(fontSize: 12, color: barColor),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
