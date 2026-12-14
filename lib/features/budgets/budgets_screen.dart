import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/budget_model.dart';
import '../../providers/app_provider.dart';
import '../savings/savings_screen.dart';

/// Budgets tab with a segmented switch between Budgets and Savings Goals.
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  bool _showSavings = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_showSavings ? 'Savings Goals' : 'Budgets',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  _showSavings
                      ? 'Save towards what matters'
                      : formatMonthYear(DateTime.now()),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      _SegmentTab(
                        label: 'Budgets',
                        icon: Icons.account_balance_wallet_rounded,
                        selected: !_showSavings,
                        onTap: () => setState(() => _showSavings = false),
                      ),
                      _SegmentTab(
                        label: 'Savings Goals',
                        icon: Icons.savings_rounded,
                        selected: _showSavings,
                        onTap: () => setState(() => _showSavings = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _showSavings ? const SavingsView() : const _BudgetsList(),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: selected ? Colors.white : scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetsList extends StatelessWidget {
  const _BudgetsList();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final budgets = provider.currentMonthBudgets;
    // Overall budget first, then category budgets.
    final sorted = [...budgets]..sort((a, b) {
        if (a.isOverall) return -1;
        if (b.isOverall) return 1;
        return a.category.compareTo(b.category);
      });

    if (sorted.isEmpty) {
      return EmptyState(
        icon: Icons.account_balance_wallet_rounded,
        title: 'No budgets this month',
        message:
            'Set an overall monthly budget or a category budget (Food, Transport…) and SpendWise will warn you at 75%, 90% and 100%.',
        buttonLabel: 'Create a budget',
        onButton: () => showBudgetDialog(context),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
      children: [
        for (final budget in sorted) ...[
          _BudgetCard(budget: budget),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 4),
        SizedBox(
          height: 54,
          child: OutlinedButton.icon(
            onPressed: () => showBudgetDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Budget'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryLight,
              side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final BudgetModel budget;
  const _BudgetCard({required this.budget});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;
    final spent = provider.budgetSpent(budget);
    final remaining = provider.budgetRemaining(budget);
    final util = provider.budgetUtilization(budget);
    final info = budget.isOverall
        ? const CategoryInfo(
            'Overall', Icons.account_balance_wallet_rounded, AppColors.primary)
        : categoryInfo(budget.category, isIncome: false);

    final Color statusColor = util >= 1
        ? AppColors.expense
        : util >= 0.9
            ? AppColors.orange
            : util >= 0.75
                ? AppColors.warning
                : AppColors.income;
    final String? warning = util >= 1
        ? 'Budget exceeded'
        : util >= 0.9
            ? '90% used — almost there'
            : util >= 0.75
                ? '75% used'
                : null;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(info.icon, color: info.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.isOverall
                          ? 'Overall Monthly Budget'
                          : budget.category,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${money(spent, provider.currency)} of ${money(budget.limit, provider.currency)}',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                '${(util * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: statusColor),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded,
                    color: scheme.onSurfaceVariant),
                onSelected: (value) {
                  if (value == 'edit') {
                    showBudgetDialog(context, existing: budget);
                  } else if (value == 'delete') {
                    _confirmDelete(context);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit budget')),
                  PopupMenuItem(value: 'delete', child: Text('Delete budget')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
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
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                remaining >= 0
                    ? '${money(remaining, provider.currency)} remaining'
                    : '${money(-remaining, provider.currency)} over budget',
                style: TextStyle(
                  color: remaining >= 0
                      ? scheme.onSurfaceVariant
                      : AppColors.expense,
                  fontWeight:
                      remaining >= 0 ? FontWeight.w400 : FontWeight.w700,
                ),
              ),
              if (warning != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 14, color: statusColor),
                      const SizedBox(width: 5),
                      Text(warning,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete budget?'),
        content: Text(
            'The ${budget.category} budget for this month will be removed. Transactions are not affected.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await provider.deleteBudget(budget.id!);
      messenger.showSnackBar(const SnackBar(content: Text('Budget deleted.')));
    }
  }
}

/// Create / edit a budget for the current month.
Future<void> showBudgetDialog(BuildContext context,
    {BudgetModel? existing}) async {
  final provider = context.read<AppProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final now = DateTime.now();

  // Categories that do not already have a budget this month.
  final taken = provider.currentMonthBudgets.map((b) => b.category).toSet();
  final options = <String>[
    'Overall',
    ...expenseCategories.map((c) => c.name),
  ]
      .where(
          (c) => existing != null ? c == existing.category : !taken.contains(c))
      .toList();

  if (options.isEmpty) {
    messenger.showSnackBar(const SnackBar(
        content: Text('Every category already has a budget this month.')));
    return;
  }

  String selected = existing?.category ?? options.first;
  final limitController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.limit == existing.limit.roundToDouble()
              ? existing.limit.toStringAsFixed(0)
              : existing.limit.toString()));

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Budget' : 'Edit Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category',
                  style: TextStyle(
                      color:
                          Theme.of(dialogContext).colorScheme.onSurfaceVariant,
                      fontSize: 13)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext)
                      .colorScheme
                      .surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color:
                          Theme.of(dialogContext).colorScheme.outlineVariant),
                ),
                child: DropdownButton<String>(
                  value: selected,
                  isExpanded: true,
                  underline: const SizedBox.shrink(),
                  items: options
                      .map((c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(
                                c == 'Overall' ? 'Overall (whole month)' : c),
                          ))
                      .toList(),
                  onChanged: existing != null
                      ? null
                      : (v) => setDialogState(() => selected = v ?? selected),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: limitController,
                autofocus: existing == null,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                ],
                decoration: appInputDecoration(dialogContext,
                    hint: 'Monthly limit',
                    prefixText: currencyPrefix(provider.currency)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: Text(existing == null ? 'Create Budget' : 'Save'),
            ),
          ],
        ),
      );
    },
  );

  if (saved != true) return;
  final limit = double.tryParse(limitController.text.replaceAll(',', ''));
  if (limit == null || limit <= 0) {
    messenger.showSnackBar(const SnackBar(
      content: Text('Please enter a valid budget limit greater than 0.'),
      backgroundColor: AppColors.expense,
    ));
    return;
  }
  if (existing == null) {
    await provider.addBudget(BudgetModel(
      category: selected,
      limit: limit,
      month: now.month,
      year: now.year,
      createdAt: now,
    ));
    messenger.showSnackBar(const SnackBar(content: Text('Budget created.')));
  } else {
    await provider.updateBudget(existing.copyWith(limit: limit));
    messenger.showSnackBar(const SnackBar(content: Text('Budget updated.')));
  }
}
