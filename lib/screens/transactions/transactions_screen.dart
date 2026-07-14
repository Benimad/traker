import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/constants/app_routes.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/widgets/empty_state.dart';
import 'package:pocketflow/widgets/transaction_tile.dart';

/// Full transaction history with search, filters, sorting and swipe actions.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(transactionFilterProvider).query;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateFilter(TransactionFilter Function(TransactionFilter) update) {
    final current = ref.read(transactionFilterProvider);
    ref.read(transactionFilterProvider.notifier).state = update(current);
  }

  Future<void> _deleteWithUndo(TransactionModel transaction) async {
    await ref.read(transactionsProvider.notifier).delete(transaction.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Transaction deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () =>
                ref.read(transactionsProvider.notifier).update(transaction),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(filteredTransactionsProvider);
    final filter = ref.watch(transactionFilterProvider);

    // Group by day while preserving current sort order.
    final groups = <DateTime, List<TransactionModel>>{};
    for (final t in transactions) {
      final day = AppDateUtils.startOfDay(t.date);
      groups.putIfAbsent(day, () => []).add(t);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: 'Filter',
            onPressed: _showFilterSheet,
            icon: Badge(
              isLabelVisible: filter.isActive,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
          PopupMenuButton<SortOption>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (sort) => _updateFilter((f) => f.copyWith(sort: sort)),
            itemBuilder: (context) => [
              for (final option in SortOption.values)
                CheckedPopupMenuItem(
                  value: option,
                  checked: filter.sort == option,
                  child: Text(option.label),
                ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'transactions_fab',
        onPressed: () => context.push(AppRoutes.addTransaction),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) =>
                  _updateFilter((f) => f.copyWith(query: value)),
              decoration: InputDecoration(
                hintText: 'Search name, category, amount, notes…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _updateFilter((f) => f.copyWith(query: ''));
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: transactions.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: filter.query.isNotEmpty || filter.isActive
                        ? 'Nothing matches'
                        : 'No transactions yet',
                    message: filter.query.isNotEmpty || filter.isActive
                        ? 'Try adjusting your search or filters.'
                        : 'Start tracking your finances today!',
                    actionLabel: filter.query.isNotEmpty || filter.isActive
                        ? null
                        : 'Add Transaction',
                    onAction: filter.query.isNotEmpty || filter.isActive
                        ? null
                        : () => context.push(AppRoutes.addTransaction),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      final day = groups.keys.elementAt(index);
                      final items = groups[day]!;
                      final dayTotal =
                          items.fold<double>(0, (s, t) => s + t.signedAmount);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppDateUtils.relativeDayLabel(day),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  (dayTotal >= 0 ? '+' : '−') +
                                      dayTotal.abs().toStringAsFixed(2),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: dayTotal >= 0
                                        ? AppColors.income
                                        : AppColors.expense,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final t in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Slidable(
                                key: ValueKey(t.id),
                                endActionPane: ActionPane(
                                  motion: const DrawerMotion(),
                                  extentRatio: 0.52,
                                  children: [
                                    SlidableAction(
                                      onPressed: (_) => context.push(
                                          AppRoutes.addTransaction,
                                          extra: t),
                                      backgroundColor: AppColors.info,
                                      foregroundColor: Colors.white,
                                      icon: Icons.edit_rounded,
                                      label: 'Edit',
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    SlidableAction(
                                      onPressed: (_) => _deleteWithUndo(t),
                                      backgroundColor: AppColors.error,
                                      foregroundColor: Colors.white,
                                      icon: Icons.delete_rounded,
                                      label: 'Delete',
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ],
                                ),
                                child: TransactionTile(
                                  transaction: t,
                                  onTap: () => context.push(
                                      AppRoutes.addTransaction,
                                      extra: t),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showFilterSheet() async {
    final categories = ref.read(categoriesProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final filter = sheetRef.watch(transactionFilterProvider);
            void update(TransactionFilter Function(TransactionFilter) fn) {
              sheetRef.read(transactionFilterProvider.notifier).state =
                  fn(sheetRef.read(transactionFilterProvider));
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Filters',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      TextButton(
                        onPressed: () {
                          sheetRef
                              .read(transactionFilterProvider.notifier)
                              .state = TransactionFilter(
                            query: filter.query,
                            sort: filter.sort,
                          );
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Type',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Income'),
                        selected: filter.type == TransactionType.income,
                        onSelected: (selected) => update((f) => selected
                            ? f.copyWith(type: TransactionType.income)
                            : f.copyWith(clearType: true)),
                      ),
                      FilterChip(
                        label: const Text('Expense'),
                        selected: filter.type == TransactionType.expense,
                        onSelected: (selected) => update((f) => selected
                            ? f.copyWith(type: TransactionType.expense)
                            : f.copyWith(clearType: true)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Category',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 100,
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final category in categories)
                            FilterChip(
                              avatar: Icon(category.icon,
                                  size: 16, color: category.color),
                              label: Text(category.name),
                              selected: filter.categoryId == category.id,
                              onSelected: (selected) => update((f) => selected
                                  ? f.copyWith(categoryId: category.id)
                                  : f.copyWith(clearCategory: true)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Date range',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text(
                            filter.dateRange == null
                                ? 'Any time'
                                : '${AppDateUtils.shortDayFormat.format(filter.dateRange!.start)}'
                                    ' – ${AppDateUtils.shortDayFormat.format(filter.dateRange!.end)}',
                          ),
                          onPressed: () async {
                            final picked = await showDateRangePicker(
                              context: context,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                              initialDateRange: filter.dateRange,
                            );
                            if (picked != null) {
                              update((f) => f.copyWith(dateRange: picked));
                            }
                          },
                        ),
                      ),
                      if (filter.dateRange != null)
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () =>
                              update((f) => f.copyWith(clearDateRange: true)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Show results'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
