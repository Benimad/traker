import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pocketflow/core/constants/app_colors.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/core/constants/app_icons.dart';
import 'package:pocketflow/core/utils/app_date_utils.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/services/ad_service.dart';

/// Create or edit a transaction. Pass [existing] to edit, or
/// [initialType] to preselect income/expense from a quick action.
class AddTransactionScreen extends ConsumerStatefulWidget {
  final TransactionModel? existing;
  final TransactionType? initialType;

  const AddTransactionScreen({super.key, this.existing, this.initialType});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  String? _categoryId;
  late DateTime _date;
  late TimeOfDay _time;
  late String _paymentMethod;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? widget.initialType ?? TransactionType.expense;
    _categoryId = existing?.categoryId;
    _date = existing?.date ?? DateTime.now();
    _time = TimeOfDay.fromDateTime(existing?.date ?? DateTime.now());
    _paymentMethod = existing?.paymentMethod ?? AppConstants.paymentMethods.first;
    _amountController = TextEditingController(
        text: existing == null ? '' : existing.amount.toStringAsFixed(2));
    _titleController = TextEditingController(text: existing?.title ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a category.')),
      );
      return;
    }

    final amount = double.parse(_amountController.text.replaceAll(',', '.'));
    final dateTime = DateTime(
        _date.year, _date.month, _date.day, _time.hour, _time.minute);
    final notifier = ref.read(transactionsProvider.notifier);

    if (_isEditing) {
      await notifier.update(widget.existing!.copyWith(
        title: _titleController.text.trim(),
        amount: amount,
        type: _type,
        categoryId: _categoryId,
        date: dateTime,
        note: _noteController.text.trim(),
        paymentMethod: _paymentMethod,
      ));
    } else {
      await notifier.add(
        title: _titleController.text.trim(),
        amount: amount,
        type: _type,
        categoryId: _categoryId!,
        date: dateTime,
        note: _noteController.text.trim(),
        paymentMethod: _paymentMethod,
      );
    }

    if (!mounted) return;
    context.pop();
    // Counted after leaving the form — ads never interrupt data entry.
    AdService.instance.recordAction();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _type == TransactionType.expense
        ? ref.watch(expenseCategoriesProvider)
        : ref.watch(incomeCategoriesProvider);
    final scheme = Theme.of(context).colorScheme;

    // Reset the selection when it doesn't belong to the current type.
    if (_categoryId != null && !categories.any((c) => c.id == _categoryId)) {
      _categoryId = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('Expense'),
                  icon: Icon(Icons.arrow_upward_rounded,
                      color: AppColors.expense),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('Income'),
                  icon: Icon(Icons.arrow_downward_rounded,
                      color: AppColors.income),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) =>
                  setState(() => _type = selection.first),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixIcon: Icon(Icons.payments_rounded),
              ),
              validator: (value) {
                final parsed =
                    double.tryParse((value ?? '').replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) {
                  return 'Enter a valid amount greater than zero.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'e.g. Groceries at Marjane',
                prefixIcon: Icon(Icons.edit_rounded),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Please enter a title.'
                  : null,
            ),
            const SizedBox(height: 20),
            Text('Category',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in categories)
                  ChoiceChip(
                    avatar: Icon(
                      category.icon,
                      size: 18,
                      color: _categoryId == category.id
                          ? scheme.onPrimary
                          : category.color,
                    ),
                    label: Text(category.name),
                    selected: _categoryId == category.id,
                    selectedColor: category.color,
                    labelStyle: TextStyle(
                      color: _categoryId == category.id
                          ? Colors.white
                          : scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) =>
                        setState(() => _categoryId = category.id),
                  ),
                ActionChip(
                  avatar: Icon(Icons.add_rounded,
                      size: 18, color: scheme.primary),
                  label: const Text('New'),
                  onPressed: _showCreateCategorySheet,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _PickerTile(
                    icon: Icons.event_rounded,
                    label: 'Date',
                    value: AppDateUtils.shortDayFormat.format(_date),
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PickerTile(
                    icon: Icons.schedule_rounded,
                    label: 'Time',
                    value: _time.format(context),
                    onTap: _pickTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Payment Method',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final method in AppConstants.paymentMethods)
                  ChoiceChip(
                    label: Text(method),
                    selected: _paymentMethod == method,
                    onSelected: (_) =>
                        setState(() => _paymentMethod = method),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: Text(_isEditing ? 'Save Changes' : 'Add Transaction'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateCategorySheet() async {
    final nameController = TextEditingController();
    var iconKey = 'other';
    var colorValue = DefaultCategories.palette.first;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('New ${_type == TransactionType.income ? 'income' : 'expense'} category',
                      style: Theme.of(sheetContext)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Icon',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final key in AppIcons.categoryKeys)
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
                  const SizedBox(height: 16),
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
                        if (name.isEmpty) return;
                        await ref.read(categoriesProvider.notifier).addCustom(
                              name: name,
                              iconKey: iconKey,
                              colorValue: colorValue,
                              isIncome: _type == TransactionType.income,
                            );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('Create Category'),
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
    Future.delayed(const Duration(seconds: 1), nameController.dispose);
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
