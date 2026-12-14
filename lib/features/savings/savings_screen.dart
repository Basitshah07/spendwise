import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/savings_goal_model.dart';
import '../../providers/app_provider.dart';

/// Savings goals list (embedded in the Budgets tab and reachable from Profile).
class SavingsView extends StatelessWidget {
  const SavingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    if (provider.goals.isEmpty) {
      return EmptyState(
        icon: Icons.savings_rounded,
        title: 'No savings goals yet',
        message:
            'Create a goal — a new laptop, an emergency fund, a trip — and track your progress.',
        buttonLabel: 'Create a goal',
        onButton: () => showGoalDialog(context),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
      children: [
        for (final goal in provider.goals) ...[
          _GoalCard(goal: goal),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 4),
        SizedBox(
          height: 54,
          child: OutlinedButton.icon(
            onPressed: () => showGoalDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Savings Goal'),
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

class _GoalCard extends StatelessWidget {
  final SavingsGoalModel goal;
  const _GoalCard({required this.goal});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;
    final pct = (goal.progress * 100).toStringAsFixed(0);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Progress ring
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: goal.progress,
                        strokeWidth: 7,
                        backgroundColor: scheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            goal.isComplete
                                ? AppColors.income
                                : AppColors.primary),
                      ),
                    ),
                    Text('$pct%',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${money(goal.currentAmount, provider.currency)} of '
                      '${money(goal.targetAmount, provider.currency)}',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      goal.isComplete
                          ? 'Goal reached — well done!'
                          : '${money(goal.remaining, provider.currency)} to go • by ${formatDate(goal.targetDate)}',
                      style: TextStyle(
                        color: goal.isComplete
                            ? AppColors.income
                            : scheme.onSurfaceVariant,
                        fontSize: 12.5,
                        fontWeight:
                            goal.isComplete ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded,
                    color: scheme.onSurfaceVariant),
                onSelected: (value) {
                  if (value == 'edit') {
                    showGoalDialog(context, existing: goal);
                  } else if (value == 'delete') {
                    _confirmDelete(context);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit goal')),
                  PopupMenuItem(value: 'delete', child: Text('Delete goal')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: goal.progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 9,
                backgroundColor: scheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(
                    goal.isComplete ? AppColors.income : AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _showContributionDialog(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Contribution'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(
                    fontFamily: 'Inter', fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showContributionDialog(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final controller = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Add to "${goal.title}"'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
          ],
          decoration: appInputDecoration(dialogContext,
              hint: 'Amount', prefixText: currencyPrefix(provider.currency)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value =
                  double.tryParse(controller.text.replaceAll(',', ''));
              Navigator.of(dialogContext).pop(value);
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (amount == null) return;
    if (amount <= 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter an amount greater than 0.'),
          backgroundColor: AppColors.expense,
        ));
      }
      return;
    }
    await provider.addContribution(goal.id!, amount);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Added ${money(amount, provider.currency)} to "${goal.title}".'),
      ));
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete savings goal?'),
        content: Text(
            '"${goal.title}" and its contribution history will be removed.'),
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
      await provider.deleteGoal(goal.id!);
      messenger
          .showSnackBar(const SnackBar(content: Text('Savings goal deleted.')));
    }
  }
}

/// Create / edit a savings goal.
Future<void> showGoalDialog(BuildContext context,
    {SavingsGoalModel? existing}) async {
  final provider = context.read<AppProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final titleController = TextEditingController(text: existing?.title ?? '');
  final targetController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.targetAmount == existing.targetAmount.roundToDouble()
              ? existing.targetAmount.toStringAsFixed(0)
              : existing.targetAmount.toString()));
  final savedController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.currentAmount == existing.currentAmount.roundToDouble()
              ? existing.currentAmount.toStringAsFixed(0)
              : existing.currentAmount.toString()));
  DateTime targetDate = existing?.targetDate ??
      DateTime(DateTime.now().year, DateTime.now().month + 6, 1);

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Savings Goal' : 'Edit Goal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: appInputDecoration(dialogContext,
                      hint: 'Goal title (e.g. New Laptop)',
                      icon: Icons.flag_rounded),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: targetController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                  ],
                  decoration: appInputDecoration(dialogContext,
                      hint: 'Target amount',
                      prefixText: currencyPrefix(provider.currency)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: savedController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                  ],
                  decoration: appInputDecoration(dialogContext,
                      hint: 'Already saved (optional)',
                      prefixText: currencyPrefix(provider.currency)),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogContext,
                      initialDate: targetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(DateTime.now().year + 10),
                    );
                    if (picked != null) {
                      setDialogState(() => targetDate = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(dialogContext)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month_rounded,
                            color: Theme.of(dialogContext)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 12),
                        Text('Target: ${formatDate(targetDate)}'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: Text(existing == null ? 'Create Goal' : 'Save'),
            ),
          ],
        ),
      );
    },
  );

  if (saved != true) return;
  final title = titleController.text.trim();
  final target = double.tryParse(targetController.text.replaceAll(',', ''));
  final alreadySaved =
      double.tryParse(savedController.text.replaceAll(',', '')) ?? 0;
  if (title.isEmpty || target == null || target <= 0 || alreadySaved < 0) {
    messenger.showSnackBar(const SnackBar(
      content: Text('Please enter a title and a valid target amount.'),
      backgroundColor: AppColors.expense,
    ));
    return;
  }
  if (existing == null) {
    await provider.addGoal(SavingsGoalModel(
      title: title,
      targetAmount: target,
      currentAmount: alreadySaved,
      targetDate: targetDate,
      createdAt: DateTime.now(),
    ));
    messenger
        .showSnackBar(const SnackBar(content: Text('Savings goal created.')));
  } else {
    await provider.updateGoal(existing.copyWith(
      title: title,
      targetAmount: target,
      currentAmount: alreadySaved,
      targetDate: targetDate,
    ));
    messenger
        .showSnackBar(const SnackBar(content: Text('Savings goal updated.')));
  }
}
