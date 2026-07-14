import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:pocketflow/core/utils/currency_formatter.dart';
import 'package:pocketflow/models/category_model.dart';

/// Interactive donut chart of expenses per category with a legend.
class ExpensePieChart extends StatefulWidget {
  /// (categoryId, amount) pairs, largest first.
  final List<MapEntry<String, double>> data;
  final Map<String, CategoryModel> categories;
  final String currencyCode;

  const ExpensePieChart({
    super.key,
    required this.data,
    required this.categories,
    required this.currencyCode,
  });

  @override
  State<ExpensePieChart> createState() => _ExpensePieChartState();
}

class _ExpensePieChartState extends State<ExpensePieChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final total = widget.data.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 52,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      setState(() {
                        if (!event.isInterestedForInteractions ||
                            response?.touchedSection == null) {
                          _touchedIndex = -1;
                        } else {
                          _touchedIndex =
                              response!.touchedSection!.touchedSectionIndex;
                        }
                      });
                    },
                  ),
                  sections: [
                    for (var i = 0; i < widget.data.length; i++)
                      _section(i, total),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  Text(
                    CurrencyFormatter.compact(total, widget.currencyCode),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final entry in widget.data.take(8)) _legendItem(entry),
          ],
        ),
      ],
    );
  }

  PieChartSectionData _section(int index, double total) {
    final entry = widget.data[index];
    final category = widget.categories[entry.key];
    final isTouched = index == _touchedIndex;
    final percent = entry.value / total * 100;
    return PieChartSectionData(
      value: entry.value,
      color: category?.color ?? Colors.grey,
      radius: isTouched ? 46 : 38,
      title: percent >= 6 ? '${percent.toStringAsFixed(0)}%' : '',
      titleStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }

  Widget _legendItem(MapEntry<String, double> entry) {
    final category = widget.categories[entry.key];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: category?.color ?? Colors.grey,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          category?.name ?? 'Other',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
