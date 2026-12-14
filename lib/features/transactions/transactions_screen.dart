import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/transaction_tile.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_provider.dart';
import 'transaction_detail_screen.dart';

/// Transaction history: search, type/category filters, sort, daily groups,
/// swipe-to-delete with confirmation.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  String _typeFilter = 'all'; // all | income | expense
  String? _categoryFilter;
  bool _newestFirst = true;

  List<TransactionModel> _filtered(AppProvider provider) {
    final list = provider.transactions.where((t) {
      if (_typeFilter != 'all' && t.type != _typeFilter) return false;
      if (_categoryFilter != null && t.category != _categoryFilter) {
        return false;
      }
      if (_query.isNotEmpty &&
          !t.title.toLowerCase().contains(_query.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    list.sort((a, b) =>
        _newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final scheme = Theme.of(context).colorScheme;
    final filtered = _filtered(provider);

    final income =
        filtered.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
    final expense =
        filtered.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

    // Group by calendar day, preserving sort order.
    final groups = <DateTime, List<TransactionModel>>{};
    for (final t in filtered) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      groups.putIfAbsent(day, () => []).add(t);
    }
    final days = groups.keys.toList();

    final allCategories = <String>{
      ...expenseCategories.map((c) => c.name),
      ...incomeCategories.map((c) => c.name),
    }.toList()
      ..sort();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transactions',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) => setState(() => _query = v.trim()),
                  decoration: appInputDecoration(context,
                      hint: 'Search by title…', icon: Icons.search_rounded),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _typeFilter == 'all',
                      onTap: () => setState(() => _typeFilter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Income',
                      selected: _typeFilter == 'income',
                      onTap: () => setState(() => _typeFilter = 'income'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Expenses',
                      selected: _typeFilter == 'expense',
                      onTap: () => setState(() => _typeFilter = 'expense'),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: _newestFirst
                          ? 'Sorted: newest first'
                          : 'Sorted: oldest first',
                      onPressed: () =>
                          setState(() => _newestFirst = !_newestFirst),
                      icon: Icon(_newestFirst
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded),
                      color: AppColors.primaryLight,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.filter_list_rounded,
                        size: 19, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Text('Category:',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(width: 10),
                    DropdownButton<String?>(
                      value: _categoryFilter,
                      underline: const SizedBox.shrink(),
                      hint: const Text('All categories'),
                      items: [
                        const DropdownMenuItem<String?>(
                            value: null, child: Text('All categories')),
                        ...allCategories.map((c) => DropdownMenuItem<String?>(
                            value: c, child: Text(c))),
                      ],
                      onChanged: (v) => setState(() => _categoryFilter = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Totals for the current filter
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  child: Row(
                    children: [
                      _TotalStat(
                          label: 'Income',
                          value: money(income, provider.currency),
                          color: AppColors.income),
                      _TotalStat(
                          label: 'Expenses',
                          value: money(expense, provider.currency),
                          color: AppColors.expense),
                      _TotalStat(
                          label: 'Net',
                          value: money(income - expense, provider.currency),
                          color: AppColors.primaryLight),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: provider.transactions.isEmpty
                        ? 'No transactions yet'
                        : 'Nothing matches',
                    message: provider.transactions.isEmpty
                        ? 'Tap the + button to add your first transaction, or load demo data from Profile.'
                        : 'Try a different search or clear the filters.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
                    itemCount: days.length,
                    itemBuilder: (context, index) {
                      final day = days[index];
                      final items = groups[day]!;
                      final dayNet = items.fold<double>(
                          0, (s, t) => s + (t.isIncome ? t.amount : -t.amount));
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(dayLabel(day),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5)),
                                Text(
                                  signedMoney(dayNet.abs(), provider.currency,
                                      isIncome: dayNet >= 0),
                                  style: TextStyle(
                                    color: dayNet >= 0
                                        ? AppColors.income
                                        : AppColors.expense,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            child: Column(
                              children: [
                                for (final t in items)
                                  Dismissible(
                                    key: ValueKey('txn-${t.id}'),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 18),
                                      decoration: BoxDecoration(
                                        color: AppColors.expense
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.expense),
                                    ),
                                    confirmDismiss: (_) =>
                                        _confirmDelete(context, t),
                                    onDismissed: (_) async {
                                      await context
                                          .read<AppProvider>()
                                          .deleteTransaction(t.id!);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text(
                                                    'Transaction deleted.')));
                                      }
                                    },
                                    child: TransactionTile(
                                      transaction: t,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              TransactionDetailScreen(
                                                  transactionId: t.id!),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext context, TransactionModel t) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text(
            '"${t.title}" will be permanently removed and your balance recalculated.'),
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
    return result ?? false;
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : scheme.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
              color: selected ? AppColors.primary : scheme.outlineVariant),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: selected ? Colors.white : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _TotalStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _TotalStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w700, fontSize: 14.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
