import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../providers/app_provider.dart';
import '../transactions/add_transaction_screen.dart';
import '../transactions/transaction_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => context.read<AppProvider>().loadAll(),
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            // ------------------------------------------------ header
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    initials(provider.userName),
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$_greeting,',
                          style: TextStyle(
                              color: scheme.onSurfaceVariant, fontSize: 13)),
                      Text(provider.userName,
                          style: Theme.of(context).textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                _NotificationButton(provider: provider),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              formatMonthYear(DateTime.now()),
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 18),

            // ------------------------------------------------ balance card
            _BalanceCard(provider: provider),
            const SizedBox(height: 18),

            // ------------------------------------------------ quick actions
            Row(
              children: [
                _QuickAction(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Add Expense',
                  color: AppColors.expense,
                  onTap: () => _openAdd(context, 'expense'),
                ),
                const SizedBox(width: 12),
                _QuickAction(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Add Income',
                  color: AppColors.income,
                  onTap: () => _openAdd(context, 'income'),
                ),
                const SizedBox(width: 12),
                _QuickAction(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  color: AppColors.primary,
                  onTap: () => onNavigate(2),
                ),
              ],
            ),
            const SizedBox(height: 26),

            if (provider.transactions.isEmpty)
              AppCard(
                child: EmptyState(
                  icon: Icons.account_balance_wallet_rounded,
                  title: 'No transactions yet',
                  message:
                      'Add your first income or expense, or load Pakistani demo data to see SpendWise in action.',
                  buttonLabel: 'Load demo data',
                  onButton: () => context.read<AppProvider>().loadDemoData(),
                ),
              )
            else ...[
              // ------------------------------------------ weekly chart
              SectionHeader(
                title: 'Weekly Spending',
                actionLabel: 'Analytics',
                onAction: () => onNavigate(2),
              ),
              AppCard(child: _WeeklyBarChart(provider: provider)),
              const SizedBox(height: 26),

              // ------------------------------------------ budget overview
              SectionHeader(
                title: 'Monthly Budget',
                actionLabel: 'Manage',
                onAction: () => onNavigate(3),
              ),
              _BudgetOverview(provider: provider, onTap: () => onNavigate(3)),
              const SizedBox(height: 26),

              // ------------------------------------------ recent
              SectionHeader(
                title: 'Recent Transactions',
                actionLabel: 'View All',
                onAction: () => onNavigate(1),
              ),
              AppCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    for (final t in provider.recentTransactions)
                      TransactionTile(
                        transaction: t,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TransactionDetailScreen(transactionId: t.id!),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openAdd(BuildContext context, String type) {
    Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => AddTransactionScreen(initialType: type)),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final AppProvider provider;
  const _NotificationButton({required this.provider});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final warnings = provider.notifications ? provider.budgetWarnings : [];
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: IconButton(
            icon: const Icon(Icons.notifications_rounded),
            onPressed: () => _showSheet(context, warnings.length),
          ),
        ),
        if (warnings.isNotEmpty)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                  color: AppColors.expense, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }

  void _showSheet(BuildContext context, int count) {
    final provider = context.read<AppProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final warnings = provider.budgetWarnings;
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notifications',
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 14),
              if (!provider.notifications)
                const Text(
                    'Notifications are turned off. Enable them in Profile → Settings.')
              else if (warnings.isEmpty)
                const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.income),
                    SizedBox(width: 10),
                    Expanded(
                        child: Text(
                            'All good — no budget is above 75% this month.')),
                  ],
                )
              else
                for (final b in warnings)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Icon(
                          provider.budgetUtilization(b) >= 1
                              ? Icons.error_rounded
                              : Icons.warning_amber_rounded,
                          color: provider.budgetUtilization(b) >= 1
                              ? AppColors.expense
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${b.category} budget is '
                            '${(provider.budgetUtilization(b) * 100).toStringAsFixed(0)}% used '
                            '(${money(provider.budgetSpent(b), provider.currency)} of '
                            '${money(b.limit, provider.currency)}).',
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final AppProvider provider;
  const _BalanceCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final hidden = provider.hideBalance;
    String fmt(double v) => hidden ? '••••••' : money(v, provider.currency);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: AppColors.balanceGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.38),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 13.5)),
              InkWell(
                onTap: () => context.read<AppProvider>().toggleHideBalance(),
                borderRadius: BorderRadius.circular(99),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    hidden
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: provider.totalBalance),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              hidden ? '••••••' : money(value, provider.currency),
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _BalanceStat(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Income (month)',
                  value: fmt(provider.incomeThisMonth),
                ),
              ),
              Container(width: 1, height: 38, color: Colors.white24),
              const SizedBox(width: 18),
              Expanded(
                child: _BalanceStat(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Expenses (month)',
                  value: fmt(provider.expenseThisMonth),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _BalanceStat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: Colors.white70),
            const SizedBox(width: 5),
            Flexible(
              child: Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(label,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  final AppProvider provider;
  const _WeeklyBarChart({required this.provider});

  @override
  Widget build(BuildContext context) {
    final days = provider.last7DaysSpending;
    final maxY = days.fold<double>(0, (m, d) => math.max(m, d.amount));
    final scheme = Theme.of(context).colorScheme;
    final todayIndex = days.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Last 7 days',
                style: TextStyle(color: scheme.onSurfaceVariant)),
            Text(
              money(days.fold<double>(0, (s, d) => s + d.amount),
                  provider.currency),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 170,
          child: BarChart(
            BarChartData(
              maxY: maxY <= 0 ? 100 : maxY * 1.25,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    return BarTooltipItem(
                      money(rod.toY, provider.currency),
                      const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    );
                  },
                ),
              ),
              titlesData: FlTitlesData(
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    getTitlesWidget: (value, meta) => Text(
                      compactNumber(value),
                      style: TextStyle(
                          color: scheme.onSurfaceVariant, fontSize: 10.5),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= days.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          formatDayShort(days[i].day),
                          style: TextStyle(
                            color: i == todayIndex
                                ? AppColors.primaryLight
                                : scheme.onSurfaceVariant,
                            fontSize: 11.5,
                            fontWeight: i == todayIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: List.generate(days.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: days[i].amount,
                      width: 20,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(7)),
                      color: i == todayIndex
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.45),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

class _BudgetOverview extends StatelessWidget {
  final AppProvider provider;
  final VoidCallback onTap;
  const _BudgetOverview({required this.provider, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final budget = provider.overallBudget;
    final scheme = Theme.of(context).colorScheme;
    if (budget == null) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet_rounded,
                color: AppColors.primaryLight, size: 30),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                  'No monthly budget set yet. Tap to create one and stay in control.'),
            ),
            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
          ],
        ),
      );
    }
    final spent = provider.budgetSpent(budget);
    final remaining = provider.budgetRemaining(budget);
    final util = provider.budgetUtilization(budget);
    final Color barColor = util >= 1
        ? AppColors.expense
        : util >= 0.9
            ? AppColors.orange
            : util >= 0.75
                ? AppColors.warning
                : AppColors.primary;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${money(spent, provider.currency)} spent',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              Text(
                '${(util * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                    color: barColor, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            remaining >= 0
                ? '${money(remaining, provider.currency)} remaining of ${money(budget.limit, provider.currency)}'
                : '${money(-remaining, provider.currency)} over your ${money(budget.limit, provider.currency)} budget',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: util.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 10,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
