import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/utils/analytics.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/repositories/transaction_repository.dart';
import 'package:uuid/uuid.dart';

/// Keeps all transactions in memory, sorted newest first, mirrored to Hive.
class TransactionsNotifier extends StateNotifier<List<TransactionModel>> {
  final TransactionRepository _repo;

  TransactionsNotifier(this._repo) : super(const []) {
    state = _repo.getAll();
  }

  Future<TransactionModel> add({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required DateTime date,
    String note = '',
    String paymentMethod = 'Cash',
  }) async {
    final transaction = TransactionModel(
      id: const Uuid().v4(),
      title: title,
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note,
      paymentMethod: paymentMethod,
      createdAt: DateTime.now(),
    );
    await _repo.upsert(transaction);
    state = _repo.getAll();
    return transaction;
  }

  Future<void> update(TransactionModel transaction) async {
    await _repo.upsert(transaction);
    state = _repo.getAll();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  /// Re-reads from Hive (used after a backup restore).
  void reload() => state = _repo.getAll();
}

final transactionRepositoryProvider =
    Provider<TransactionRepository>((ref) => const TransactionRepository());

final transactionsProvider =
    StateNotifierProvider<TransactionsNotifier, List<TransactionModel>>((ref) {
  return TransactionsNotifier(ref.watch(transactionRepositoryProvider));
});

// --------------------------------------------------------------- Filtering

enum SortOption { dateDesc, dateAsc, amountDesc, amountAsc }

extension SortOptionLabel on SortOption {
  String get label => switch (this) {
        SortOption.dateDesc => 'Newest first',
        SortOption.dateAsc => 'Oldest first',
        SortOption.amountDesc => 'Highest amount',
        SortOption.amountAsc => 'Lowest amount',
      };
}

/// Filter/sort state for the transactions screen.
class TransactionFilter extends Equatable {
  final String query;
  final TransactionType? type;
  final String? categoryId;
  final DateTimeRange? dateRange;
  final SortOption sort;

  const TransactionFilter({
    this.query = '',
    this.type,
    this.categoryId,
    this.dateRange,
    this.sort = SortOption.dateDesc,
  });

  bool get isActive =>
      type != null || categoryId != null || dateRange != null;

  TransactionFilter copyWith({
    String? query,
    TransactionType? type,
    bool clearType = false,
    String? categoryId,
    bool clearCategory = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
    SortOption? sort,
  }) {
    return TransactionFilter(
      query: query ?? this.query,
      type: clearType ? null : (type ?? this.type),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      sort: sort ?? this.sort,
    );
  }

  @override
  List<Object?> get props => [query, type, categoryId, dateRange, sort];
}

final transactionFilterProvider =
    StateProvider<TransactionFilter>((ref) => const TransactionFilter());

/// Transactions after applying search, filters and sorting.
final filteredTransactionsProvider = Provider<List<TransactionModel>>((ref) {
  final transactions = ref.watch(transactionsProvider);
  final filter = ref.watch(transactionFilterProvider);
  final categories = ref.watch(categoriesByIdProvider);

  var result = transactions.where((t) {
    if (filter.type != null && t.type != filter.type) return false;
    if (filter.categoryId != null && t.categoryId != filter.categoryId) {
      return false;
    }
    final range = filter.dateRange;
    if (range != null) {
      if (t.date.isBefore(AppDateUtils.startOfDay(range.start)) ||
          t.date.isAfter(AppDateUtils.endOfDay(range.end))) {
        return false;
      }
    }
    final query = filter.query.trim().toLowerCase();
    if (query.isNotEmpty) {
      final categoryName = categories[t.categoryId]?.name.toLowerCase() ?? '';
      final haystack = '${t.title} ${t.note} $categoryName '
              '${t.amount.toStringAsFixed(2)} ${t.paymentMethod}'
          .toLowerCase();
      if (!haystack.contains(query)) return false;
    }
    return true;
  }).toList();

  switch (filter.sort) {
    case SortOption.dateDesc:
      result.sort((a, b) => b.date.compareTo(a.date));
    case SortOption.dateAsc:
      result.sort((a, b) => a.date.compareTo(b.date));
    case SortOption.amountDesc:
      result.sort((a, b) => b.amount.compareTo(a.amount));
    case SortOption.amountAsc:
      result.sort((a, b) => a.amount.compareTo(b.amount));
  }
  return result;
});

// --------------------------------------------------------------- Dashboard

/// Aggregates shown on the dashboard.
class DashboardStats {
  final double totalBalance;
  final double monthIncome;
  final double monthExpense;
  final double totalSaved;
  final int streak;
  final List<MonthlyTotals> overview;

  const DashboardStats({
    required this.totalBalance,
    required this.monthIncome,
    required this.monthExpense,
    required this.totalSaved,
    required this.streak,
    required this.overview,
  });
}

final dashboardStatsProvider = Provider<DashboardStats>((ref) {
  final transactions = ref.watch(transactionsProvider);
  final now = DateTime.now();
  final thisMonth = Analytics.inRange(
    transactions,
    AppDateUtils.startOfMonth(now),
    AppDateUtils.endOfMonth(now),
  );
  return DashboardStats(
    totalBalance:
        Analytics.sumIncome(transactions) - Analytics.sumExpense(transactions),
    monthIncome: Analytics.sumIncome(thisMonth),
    monthExpense: Analytics.sumExpense(thisMonth),
    totalSaved: 0, // filled by goals provider where needed
    streak: Analytics.trackingStreak(transactions),
    overview: Analytics.monthlySeries(transactions, 6),
  );
});
