import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pocketflow/core/constants/app_icons.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/providers/goal_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/services/ad_service.dart';
import 'package:pocketflow/widgets/empty_state.dart';
import 'package:pocketflow/widgets/goal_celebration.dart';

/// Savings goals: create goals, add money, track completion.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(goalsProvider);
    final currency = ref.watch(currencyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Savings Goals')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'goals_fab',
        onPressed: () => _showGoalSheet(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Goal'),
      ),
      body: goals.isEmpty
          ? EmptyState(
              icon: Icons.savings_rounded,
              title: 'No goals created',
              message:
                  'Dream big! Create a savings goal and track every step towards it.',
              actionLabel: 'Create Goal',
              onAction: () => _showGoalSheet(context, ref),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: goals.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _GoalCard(
                goal: goals[index],
                currency: currency,
                onAddMoney: () => _showAddMoneyDialog(context, ref, goals[index]),
                onEdit: () => _showGoalSheet(context, ref, existing: goals[index]),
                onDelete: () =>
                    ref.read(goalsProvider.notifier).delete(goals[index].id),
              ),
            ),
    );
  }

  Future<void> _showAddMoneyDialog(
      BuildContext context, WidgetRef ref, GoalModel goal) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add to "${goal.name}"'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Amount',
            prefixIcon: Icon(Icons.savings_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final amount =
                  double.tryParse(controller.text.replaceAll(',', '.'));
              if (amount == null || amount <= 0) return;
              final wasCompleted = goal.isCompleted;
              await ref.read(goalsProvider.notifier).addMoney(goal.id, amount);
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              // Celebrate the moment the goal crosses the finish line.
              final updated = ref
                  .read(goalsProvider)
                  .firstWhere((g) => g.id == goal.id, orElse: () => goal);
              if (!wasCompleted && updated.isCompleted && context.mounted) {
                await showGoalCelebration(context, updated);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    // Deferred: the dialog's exit animation may still reference the field.
    Future.delayed(const Duration(seconds: 1), controller.dispose);
  }

  Future<void> _showGoalSheet(BuildContext context, WidgetRef ref,
      {GoalModel? existing}) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final targetController = TextEditingController(
        text: existing == null ? '' : existing.targetAmount.toStringAsFixed(2));
    DateTime? deadline = existing?.deadline;
    var iconKey = existing?.iconKey ?? 'goal_star';
    var colorValue = existing?.colorValue ?? DefaultCategories.palette.first;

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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null ? 'Create Goal' : 'Edit Goal',
                      style: Theme.of(sheetContext)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Goal name',
                        hintText: 'e.g. New laptop',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: targetController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Target amount',
                        prefixIcon: Icon(Icons.flag_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(deadline == null
                          ? 'Deadline (optional)'
                          : DateFormat('d MMM yyyy').format(deadline!)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: sheetContext,
                          initialDate:
                              deadline ?? DateTime.now().add(const Duration(days: 90)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setSheetState(() => deadline = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    const Text('Icon',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final key in AppIcons.goalKeys)
                          InkWell(
                            onTap: () => setSheetState(() => iconKey = key),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: iconKey == key
                                    ? Color(colorValue).withValues(alpha: 0.2)
                                    : Theme.of(sheetContext)
                                        .colorScheme
                                        .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                border: iconKey == key
                                    ? Border.all(color: Color(colorValue))
                                    : null,
                              ),
                              child: Icon(AppIcons.resolve(key),
                                  size: 20,
                                  color: iconKey == key
                                      ? Color(colorValue)
                                      : null),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Color',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in DefaultCategories.palette)
                          InkWell(
                            onTap: () =>
                                setSheetState(() => colorValue = value),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(value),
                                shape: BoxShape.circle,
                              ),
                              child: colorValue == value
                                  ? const Icon(Icons.check_rounded,
                                      color: Colors.white, size: 18)
                                  : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          final target = double.tryParse(
                              targetController.text.replaceAll(',', '.'));
                          if (name.isEmpty || target == null || target <= 0) {
                            return;
                          }
                          final notifier = ref.read(goalsProvider.notifier);
                          if (existing == null) {
                            await notifier.add(
                              name: name,
                              targetAmount: target,
                              deadline: deadline,
                              iconKey: iconKey,
                              colorValue: colorValue,
                            );
                            AdService.instance.recordAction();
                          } else {
                            await notifier.update(existing.copyWith(
                              name: name,
                              targetAmount: target,
                              deadline: deadline,
                              clearDeadline: deadline == null,
                              iconKey: iconKey,
                              colorValue: colorValue,
                            ));
                          }
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        child: Text(
                            existing == null ? 'Create Goal' : 'Save Changes'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    // Deferred: the sheet's exit animation may still reference the fields.
    Future.delayed(const Duration(seconds: 1), () {
      nameController.dispose();
      targetController.dispose();
    });
  }
}

class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final String currency;
  final VoidCallback onAddMoney;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalCard({
    required this.goal,
    required this.currency,
    required this.onAddMoney,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final daysLeft =
        goal.deadline?.difference(DateTime.now()).inDays;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: goal.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(goal.icon, color: goal.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.w700)),
                      if (goal.deadline != null)
                        Text(
                          daysLeft != null && daysLeft >= 0
                              ? '$daysLeft days left'
                              : 'Deadline passed',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                if (goal.isCompleted)
                  const Icon(Icons.verified_rounded,
                      color: Color(0xFF2ECC71))
                else
                  IconButton.filledTonal(
                    tooltip: 'Add money',
                    onPressed: onAddMoney,
                    icon: const Icon(Icons.add_rounded),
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
                value: goal.progress,
                minHeight: 10,
                backgroundColor: scheme.surfaceContainerHighest,
                color: goal.color,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${CurrencyFormatter.format(goal.savedAmount, currency)} of '
                  '${CurrencyFormatter.format(goal.targetAmount, currency)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${(goal.progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: goal.color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
