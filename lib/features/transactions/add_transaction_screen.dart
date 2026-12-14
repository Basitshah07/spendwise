import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/categories.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utilities/formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/app_provider.dart';

/// Add a new transaction, or edit an existing one when [existing] is set.
class AddTransactionScreen extends StatefulWidget {
  final String initialType; // 'expense' or 'income'
  final TransactionModel? existing;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'expense',
    this.existing,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late String _type;
  late String _category;
  late String _paymentMethod;
  late DateTime _date;
  late final TextEditingController _amountController;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  bool _saving = false;

  bool get _isIncome => _type == 'income';
  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _category = e?.category ?? (_isIncome ? 'Salary' : 'Food');
    _paymentMethod = e?.paymentMethod ?? 'Cash';
    _date = e?.date ?? DateTime.now();
    _amountController =
        TextEditingController(text: e == null ? '' : _trimAmount(e.amount));
    _titleController = TextEditingController(text: e?.title ?? '');
    _descriptionController = TextEditingController(text: e?.description ?? '');
  }

  String _trimAmount(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _setType(String type) {
    if (_type == type) return;
    setState(() {
      _type = type;
      _category = _isIncome ? 'Salary' : 'Food';
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = DateTime(
          picked.year, picked.month, picked.day, _date.hour, _date.minute));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.expense),
    );
  }

  Future<void> _save() async {
    final amount =
        double.tryParse(_amountController.text.replaceAll(',', '').trim());
    final title = _titleController.text.trim();
    if (amount == null || amount <= 0) {
      _showError('Please enter a valid amount greater than 0.');
      return;
    }
    if (title.isEmpty) {
      _showError('Please enter a title for this transaction.');
      return;
    }
    setState(() => _saving = true);
    final provider = context.read<AppProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final now = DateTime.now();
    try {
      if (_isEditing) {
        await provider.updateTransaction(widget.existing!.copyWith(
          title: title,
          amount: amount,
          type: _type,
          category: _category,
          paymentMethod: _paymentMethod,
          description: _descriptionController.text.trim(),
          date: _date,
          updatedAt: now,
        ));
      } else {
        await provider.addTransaction(TransactionModel(
          title: title,
          amount: amount,
          type: _type,
          category: _category,
          paymentMethod: _paymentMethod,
          description: _descriptionController.text.trim(),
          date: _date,
          createdAt: now,
          updatedAt: now,
        ));
      }
      HapticFeedback.lightImpact();
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(
        content: Text(_isEditing
            ? 'Transaction updated.'
            : '${_isIncome ? 'Income' : 'Expense'} added: ${money(amount, provider.currency)}'),
      ));
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('Could not save transaction. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = context.watch<AppProvider>().currency;
    final scheme = Theme.of(context).colorScheme;
    final categories = _isIncome ? incomeCategories : expenseCategories;
    final accent = _isIncome ? AppColors.income : AppColors.primary;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction',
            style: Theme.of(context).textTheme.titleLarge),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Type toggle
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _TypeTab(
                  label: 'Expense',
                  selected: !_isIncome,
                  color: AppColors.primary,
                  onTap: () => _setType('expense'),
                ),
                _TypeTab(
                  label: 'Income',
                  selected: _isIncome,
                  color: AppColors.income,
                  onTap: () => _setType('income'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          // Amount
          Text('Amount',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
          const SizedBox(height: 6),
          // Currency prefix as a real widget so "PKR" is always visible
          // (InputDecoration.prefixText hides until the field is focused).
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                currencyPrefix(currency).trim(),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  style: const TextStyle(
                    fontFamily: 'Space Grotesk',
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(color: scheme.outlineVariant),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ],
          ),
          Divider(color: scheme.outlineVariant),
          const SizedBox(height: 22),

          // Title
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: appInputDecoration(context,
                hint: _isIncome
                    ? 'Title (e.g. Monthly Salary)'
                    : 'Title (e.g. Chicken Biryani)',
                icon: Icons.edit_note_rounded),
          ),
          const SizedBox(height: 24),

          // Category grid
          Text('Category', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, i) {
              final c = categories[i];
              final selected = c.name == _category;
              return InkWell(
                onTap: () => setState(() => _category = c.name),
                borderRadius: BorderRadius.circular(16),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: selected
                        ? c.color.withValues(alpha: 0.16)
                        : scheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? c.color : scheme.outlineVariant,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(c.icon, color: c.color, size: 25),
                      const SizedBox(height: 7),
                      Text(
                        c.name,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          // Date
          Text('Date', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_month_rounded,
                      color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Text('${dayLabel(_date)} • ${formatDate(_date)}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Payment method
          Text('Payment Method',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: paymentMethods.map((method) {
              final selected = method == _paymentMethod;
              return InkWell(
                onTap: () => setState(() => _paymentMethod = method),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? accent : scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: selected ? accent : scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(paymentMethodIcon(method),
                          size: 18,
                          color: selected
                              ? Colors.white
                              : scheme.onSurfaceVariant),
                      const SizedBox(width: 8),
                      Text(
                        method,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // Description
          TextField(
            controller: _descriptionController,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: appInputDecoration(context,
                hint: 'Add a note (optional)', icon: Icons.notes_rounded),
          ),
          const SizedBox(height: 30),

          SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                textStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white))
                  : Text(_isEditing ? 'Save Changes' : 'Add Transaction'),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypeTab({
    required this.label,
    required this.selected,
    required this.color,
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
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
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
