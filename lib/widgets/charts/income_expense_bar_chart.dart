import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:pocketflow/core/constants/app_colors.dart';

/// One labeled bar-pair (income & expense) on the grouped bar chart.
class BarGroupEntry {
  final String label;
  final double income;
  final double expense;

  const BarGroupEntry({
    required this.label,
    required this.income,
    required this.expense,
  });
}

/// Grouped bar chart comparing income vs expense per bucket.
class IncomeExpenseBarChart extends StatelessWidget {
  final List<BarGroupEntry> entries;

  const IncomeExpenseBarChart({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final maxValue = entries.fold<double>(
      0,
      (m, e) => math.max(m, math.max(e.income, e.expense)),
    );
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue <= 0 ? 100 : maxValue * 1.2,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.4),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= entries.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      entries[index].label,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < entries.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 3,
                barRods: [
                  BarChartRodData(
                    toY: entries[i].income,
                    color: AppColors.income,
                    width: 7,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  BarChartRodData(
                    toY: entries[i].expense,
                    color: AppColors.expense,
                    width: 7,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
