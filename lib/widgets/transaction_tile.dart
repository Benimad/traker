import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/widgets/category_icon.dart';

/// A single transaction row used by lists across the app.
class TransactionTile extends ConsumerWidget {
  final TransactionModel transaction;
  final VoidCallback? onTap;
  final bool showTime;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showTime = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category =
        ref.watch(categoriesByIdProvider)[transaction.categoryId];
    final currency = ref.watch(currencyProvider);
    final theme = Theme.of(context);

    final subtitleParts = <String>[
      category?.name ?? 'Other',
      if (showTime) AppDateUtils.timeFormat.format(transaction.date),
      transaction.paymentMethod,
    ];

    return Card(
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CategoryIcon(category: category),
        title: Text(
          transaction.title.isEmpty
              ? (category?.name ?? 'Transaction')
              : transaction.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitleParts.join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        trailing: Text(
          CurrencyFormatter.signed(
            transaction.amount,
            currency,
            isIncome: transaction.isIncome,
          ),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
            color:
                transaction.isIncome ? AppColors.income : AppColors.expense,
          ),
        ),
      ),
    );
  }
}
