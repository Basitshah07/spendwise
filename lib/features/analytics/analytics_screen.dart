import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/app_provider.dart';

/// Financial analytics — every chart is built from stored transactions.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.month;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;

    final income = provider.incomeInRange(_range);
    final expense = provider.expenseInRange(_range);
    final net = income - expense;
    final avgDaily = provider.averageDailySpending(_range);
    final categories = provider.categoryExpenses(_range);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          Text('Analytics', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),

          // Range filter
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _RangeTab(
                    label: 'Week',
                    selected: _range == AnalyticsRange.week,
                    onTap: () => setState(() => _range = AnalyticsRange.week)),
                _RangeTab(
                    label: 'Month',
                    selected: _range == AnalyticsRange.month,
                    onTap: () => setState(() => _range = AnalyticsRange.month)),
                _RangeTab(
                    label: 'Year',
                    selected: _range == AnalyticsRange.year,
                    onTap: () => setState(() => _range = AnalyticsRange.year)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (provider.transactions.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.bar_chart_rounded,
                title: 'No data to analyse yet',
                message:
                    'Add transactions or load demo data and your charts will appear here.',
                buttonLabel: 'Load demo data',
                onButton: () => context.read<AppProvider>().loadDemoData(),
              ),
            )
          else ...[
            // Summary grid
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                // Fixed height (not aspect ratio) so card content never
                // overflows on narrow phones.
                mainAxisExtent: 130,
              ),
              children: [
                _SummaryCard(
                    label: 'Total Income',
                    value: money(income, provider.currency),
                    icon: Icons.arrow_downward_rounded,
                    color: AppColors.income),
                _SummaryCard(
                    label: 'Total Expenses',
                    value: money(expense, provider.currency),
                    icon: Icons.arrow_upward_rounded,
                    color: AppColors.expense),
                _SummaryCard(
                    label: 'Net Savings',
                    value: money(net, provider.currency),
                    icon: Icons.savings_rounded,
                    color: AppColors.primaryLight),
                _SummaryCard(
                    label: 'Avg Daily Spending',
                    value: money(avgDaily, provider.currency),
                    icon: Icons.calendar_today_rounded,
                    color: AppColors.warning),
              ],
            ),
            const SizedBox(height: 26),

            // Donut + category breakdown
            const SectionHeader(title: 'Spending by Category'),
            AppCard(
              child: categories.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                          child: Text('No expenses in this period yet.')),
                    )
                  : Column(
                      children: [
                        SizedBox(
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  sectionsSpace: 2.5,
                                  centerSpaceRadius: 62,
                                  sections: categories.map((e) {
                                    final info =
                                        categoryInfo(e.key, isIncome: false);
                                    return PieChartSectionData(
                                      value: e.value,
                                      color: info.color,
                                      radius: 34,
                                      showTitle: false,
                                    );
                                  }).toList(),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Expenses',
                                      style: TextStyle(
                                          color: scheme.onSurfaceVariant,
                                          fontSize: 12)),
                                  Text(
                                    money(expense, provider.currency),
                                    style: const TextStyle(
                                      fontFamily: 'Space Grotesk',
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final e in categories)
                          _CategoryBreakdownRow(
                            name: e.key,
                            amount: e.value,
                            total: expense,
                            currency: provider.currency,
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 26),

            // Insight + highest/lowest
            if (categories.isNotEmpty) ...[
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lightbulb_rounded,
                          color: AppColors.primaryLight),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _insight(provider, categories, expense, net),
                        style: const TextStyle(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ExtremeCard(
                      label: 'Highest Spending',
                      entry: categories.first,
                      currency: provider.currency,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ExtremeCard(
                      label: 'Lowest Spending',
                      entry: categories.last,
                      currency: provider.currency,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
            ],

            // Monthly bar chart (last 6 months)
            const SectionHeader(title: 'Monthly Expenses'),
            AppCard(child: _MonthlyBarChart(provider: provider)),
            const SizedBox(height: 26),

            // Income vs expense line chart
            const SectionHeader(title: 'Income vs Expenses'),
            AppCard(child: _TrendLineChart(provider: provider)),
          ],
        ],
      ),
    );
  }

  String _insight(AppProvider provider,
      List<MapEntry<String, double>> categories, double expense, double net) {
    final top = categories.first;
    final pct = expense <= 0 ? 0 : (top.value / expense * 100);
    final buffer = StringBuffer(
        'Your top spending category is ${top.key} at ${money(top.value, provider.currency)} '
        '(${pct.toStringAsFixed(0)}% of expenses). ');
    if (net >= 0) {
      buffer.write(
          'You saved ${money(net, provider.currency)} in this period — keep it up!');
    } else {
      buffer.write(
          'You spent ${money(-net, provider.currency)} more than you earned in this period. '
          'Consider trimming ${top.key} first.');
    }
    return buffer.toString();
  }
}

class _RangeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RangeTab(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
        ],
      ),
    );
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  final String name;
  final double amount;
  final double total;
  final String currency;
  const _CategoryBreakdownRow({
    required this.name,
    required this.amount,
    required this.total,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final info = categoryInfo(name, isIncome: false);
    final scheme = Theme.of(context).colorScheme;
    final pct = total <= 0 ? 0.0 : amount / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(info.icon, color: info.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${(pct * 100).toStringAsFixed(0)}% of total',
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
              ),
              Text(money(amount, currency),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: scheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(info.color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExtremeCard extends StatelessWidget {
  final String label;
  final MapEntry<String, double> entry;
  final String currency;
  const _ExtremeCard(
      {required this.label, required this.entry, required this.currency});

  @override
  Widget build(BuildContext context) {
    final info = categoryInfo(entry.key, isIncome: false);
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(info.icon, color: info.color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(entry.key,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(money(entry.value, currency),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

FlTitlesData _chartTitles(
  BuildContext context, {
  required List<String> bottomLabels,
}) {
  final scheme = Theme.of(context).colorScheme;
  return FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 44,
        getTitlesWidget: (value, meta) => Text(
          compactNumber(value),
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10.5),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 30,
        getTitlesWidget: (value, meta) {
          final i = value.toInt();
          if (i < 0 || i >= bottomLabels.length) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              bottomLabels[i],
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
            ),
          );
        },
      ),
    ),
  );
}

FlGridData _chartGrid(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FlGridData(
    show: true,
    drawVerticalLine: false,
    getDrawingHorizontalLine: (value) => FlLine(
      color: scheme.outlineVariant.withValues(alpha: 0.6),
      strokeWidth: 1,
    ),
  );
}

class _MonthlyBarChart extends StatelessWidget {
  final AppProvider provider;
  const _MonthlyBarChart({required this.provider});

  @override
  Widget build(BuildContext context) {
    final months = provider.last6Months;
    final maxY = months.fold<double>(0, (m, e) => math.max(m, e.expense));
    final labels =
        months.map((m) => DateFormat('MMM').format(m.month)).toList();
    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: maxY <= 0 ? 100 : maxY * 1.25,
          alignment: BarChartAlignment.spaceAround,
          gridData: _chartGrid(context),
          borderData: FlBorderData(show: false),
          titlesData: _chartTitles(context, bottomLabels: labels),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                  BarTooltipItem(
                money(rod.toY, provider.currency),
                const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          barGroups: List.generate(months.length, (i) {
            final isCurrent = i == months.length - 1;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: months[i].expense,
                  width: 22,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(7)),
                  color: isCurrent
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.45),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  final AppProvider provider;
  const _TrendLineChart({required this.provider});

  @override
  Widget build(BuildContext context) {
    final months = provider.last6Months;
    final labels =
        months.map((m) => DateFormat('MMM').format(m.month)).toList();
    final maxY = months.fold<double>(
        0, (m, e) => math.max(m, math.max(e.income, e.expense)));
    final scheme = Theme.of(context).colorScheme;

    LineChartBarData line(List<double> values, Color color) {
      return LineChartBarData(
        spots: List.generate(
            values.length, (i) => FlSpot(i.toDouble(), values[i])),
        isCurved: true,
        curveSmoothness: 0.25,
        color: color,
        barWidth: 3,
        isStrokeCapRound: true,
        dotData: const FlDotData(show: false),
        belowBarData:
            BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            _LegendDot(color: AppColors.income, label: 'Income'),
            const SizedBox(width: 18),
            _LegendDot(color: AppColors.expense, label: 'Expenses'),
            const Spacer(),
            Text('Last 6 months',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY <= 0 ? 100 : maxY * 1.2,
              gridData: _chartGrid(context),
              borderData: FlBorderData(show: false),
              titlesData: _chartTitles(context, bottomLabels: labels),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (spots) => spots.map((spot) {
                    final isIncome = spot.barIndex == 0;
                    return LineTooltipItem(
                      '${isIncome ? 'Income' : 'Expenses'}: '
                      '${money(spot.y, provider.currency)}',
                      TextStyle(
                        color: isIncome ? AppColors.income : AppColors.expense,
                        fontWeight: FontWeight.w700,
                      ),
                    );
                  }).toList(),
                ),
              ),
              lineBarsData: [
                line(months.map((m) => m.income).toList(), AppColors.income),
                line(months.map((m) => m.expense).toList(), AppColors.expense),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(fontSize: 12.5)),
      ],
    );
  }
}
