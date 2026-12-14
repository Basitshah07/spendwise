import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/database/database_helper.dart';
import '../models/budget_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';

enum AnalyticsRange { week, month, year }

/// One day of spending (for the weekly bar chart).
class DaySpending {
  final DateTime day;
  final double amount;
  const DaySpending(this.day, this.amount);
}

/// One month of income vs expense (for analytics charts).
class MonthTotal {
  final DateTime month;
  final double income;
  final double expense;
  const MonthTotal(this.month, this.income, this.expense);
}

/// Central state for SpendWise. Every figure shown in the UI is calculated
/// here from the transactions stored in SQLite — nothing is hardcoded.
class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  List<TransactionModel> transactions = [];
  List<BudgetModel> budgets = [];
  List<SavingsGoalModel> goals = [];
  bool isLoading = true;

  // Settings (persisted in SharedPreferences)
  String userName = 'Basit Shah';
  String email = '';
  String currency = 'PKR'; // Pakistan first — PKR by default.
  ThemeMode themeMode = ThemeMode.dark;
  bool notifications = true;
  bool onboardingDone = false;
  bool demoLoaded = false;
  bool hideBalance = false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    userName = prefs.getString('userName') ?? 'Basit Shah';
    email = prefs.getString('email') ?? '';
    currency = prefs.getString('currency') ?? 'PKR';
    notifications = prefs.getBool('notifications') ?? true;
    onboardingDone = prefs.getBool('onboardingDone') ?? false;
    demoLoaded = prefs.getBool('demoLoaded') ?? false;
    hideBalance = prefs.getBool('hideBalance') ?? false;
    final theme = prefs.getString('themeMode') ?? 'dark';
    themeMode = theme == 'light'
        ? ThemeMode.light
        : theme == 'system'
            ? ThemeMode.system
            : ThemeMode.dark;
    await loadAll();
  }

  Future<void> loadAll() async {
    isLoading = true;
    notifyListeners();
    transactions = await _db.getTransactions();
    budgets = await _db.getBudgets();
    goals = await _db.getGoals();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', userName);
    await prefs.setString('email', email);
    await prefs.setString('currency', currency);
    await prefs.setBool('notifications', notifications);
    await prefs.setBool('onboardingDone', onboardingDone);
    await prefs.setBool('demoLoaded', demoLoaded);
    await prefs.setBool('hideBalance', hideBalance);
    await prefs.setString(
        'themeMode',
        themeMode == ThemeMode.light
            ? 'light'
            : themeMode == ThemeMode.system
                ? 'system'
                : 'dark');
  }

  // ------------------------------------------------------------- settings
  Future<void> completeOnboarding() async {
    onboardingDone = true;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> updateProfile(String name, String mail) async {
    userName = name.trim().isEmpty ? userName : name.trim();
    email = mail.trim();
    await _db.updateUser(userName, email);
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setCurrency(String code) async {
    currency = code;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    notifications = value;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> toggleHideBalance() async {
    hideBalance = !hideBalance;
    await _saveSettings();
    notifyListeners();
  }

  // ------------------------------------------------------------------ CRUD
  Future<void> addTransaction(TransactionModel t) async {
    await _db.insertTransaction(t);
    transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel t) async {
    await _db.updateTransaction(t);
    transactions = await _db.getTransactions();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    transactions = await _db.getTransactions();
    notifyListeners();
  }

  TransactionModel? transactionById(int id) {
    for (final t in transactions) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> addBudget(BudgetModel b) async {
    await _db.insertBudget(b);
    budgets = await _db.getBudgets();
    notifyListeners();
  }

  Future<void> updateBudget(BudgetModel b) async {
    await _db.updateBudget(b);
    budgets = await _db.getBudgets();
    notifyListeners();
  }

  Future<void> deleteBudget(int id) async {
    await _db.deleteBudget(id);
    budgets = await _db.getBudgets();
    notifyListeners();
  }

  Future<void> addGoal(SavingsGoalModel g) async {
    await _db.insertGoal(g);
    goals = await _db.getGoals();
    notifyListeners();
  }

  Future<void> updateGoal(SavingsGoalModel g) async {
    await _db.updateGoal(g);
    goals = await _db.getGoals();
    notifyListeners();
  }

  Future<void> deleteGoal(int id) async {
    await _db.deleteGoal(id);
    goals = await _db.getGoals();
    notifyListeners();
  }

  Future<void> addContribution(int goalId, double amount) async {
    await _db.addContribution(goalId, amount);
    goals = await _db.getGoals();
    notifyListeners();
  }

  // ------------------------------------------------------------ demo data
  Future<void> loadDemoData() async {
    await _db.seedDemoData();
    demoLoaded = true;
    await _saveSettings();
    await loadAll();
  }

  Future<void> resetDemoData() async {
    await _db.clearAllData();
    await _db.seedDemoData();
    demoLoaded = true;
    await _saveSettings();
    await loadAll();
  }

  Future<void> clearAllData() async {
    await _db.clearAllData();
    demoLoaded = false;
    await _saveSettings();
    await loadAll();
  }

  // ---------------------------------------------------------- calculations
  double get totalIncome => transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpenses => transactions
      .where((t) => !t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  /// Total Balance = Total Income − Total Expenses
  double get totalBalance => totalIncome - totalExpenses;

  List<TransactionModel> get recentTransactions =>
      transactions.take(5).toList();

  bool _inMonth(DateTime d, int month, int year) =>
      d.month == month && d.year == year;

  double incomeForMonth(int month, int year) => transactions
      .where((t) => t.isIncome && _inMonth(t.date, month, year))
      .fold(0.0, (sum, t) => sum + t.amount);

  double expenseForMonth(int month, int year) => transactions
      .where((t) => !t.isIncome && _inMonth(t.date, month, year))
      .fold(0.0, (sum, t) => sum + t.amount);

  double get incomeThisMonth {
    final now = DateTime.now();
    return incomeForMonth(now.month, now.year);
  }

  double get expenseThisMonth {
    final now = DateTime.now();
    return expenseForMonth(now.month, now.year);
  }

  /// Expenses for each of the last 7 days (oldest → today).
  List<DaySpending> get last7DaysSpending {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final amount = transactions
          .where((t) =>
              !t.isIncome &&
              t.date.year == day.year &&
              t.date.month == day.month &&
              t.date.day == day.day)
          .fold(0.0, (sum, t) => sum + t.amount);
      return DaySpending(day, amount);
    });
  }

  /// Income vs expense totals for the last 6 months (oldest → current).
  List<MonthTotal> get last6Months {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final m = DateTime(now.year, now.month - (5 - i), 1);
      return MonthTotal(
        m,
        incomeForMonth(m.month, m.year),
        expenseForMonth(m.month, m.year),
      );
    });
  }

  // Budgets ---------------------------------------------------------------
  List<BudgetModel> get currentMonthBudgets {
    final now = DateTime.now();
    return budgets
        .where((b) => b.month == now.month && b.year == now.year)
        .toList();
  }

  BudgetModel? get overallBudget {
    for (final b in currentMonthBudgets) {
      if (b.isOverall) return b;
    }
    return null;
  }

  /// Amount spent against a budget. Category budgets count only matching
  /// expense categories in that budget's month.
  double budgetSpent(BudgetModel budget) {
    return transactions
        .where((t) =>
            !t.isIncome &&
            _inMonth(t.date, budget.month, budget.year) &&
            (budget.isOverall || t.category == budget.category))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double budgetRemaining(BudgetModel budget) =>
      budget.limit - budgetSpent(budget);

  /// 0.0 – 1.0+ (can exceed 1 when over budget).
  double budgetUtilization(BudgetModel budget) =>
      budget.limit <= 0 ? 0 : budgetSpent(budget) / budget.limit;

  /// Budgets at/above 75% — used for dashboard warnings & notifications.
  List<BudgetModel> get budgetWarnings =>
      currentMonthBudgets.where((b) => budgetUtilization(b) >= 0.75).toList();

  // Analytics -------------------------------------------------------------
  DateTime rangeStart(AnalyticsRange range) {
    final now = DateTime.now();
    switch (range) {
      case AnalyticsRange.week:
        return DateTime(now.year, now.month, now.day - 6);
      case AnalyticsRange.month:
        return DateTime(now.year, now.month, 1);
      case AnalyticsRange.year:
        return DateTime(now.year, 1, 1);
    }
  }

  List<TransactionModel> transactionsInRange(AnalyticsRange range) {
    final start = rangeStart(range);
    return transactions.where((t) => !t.date.isBefore(start)).toList();
  }

  double incomeInRange(AnalyticsRange range) => transactionsInRange(range)
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double expenseInRange(AnalyticsRange range) => transactionsInRange(range)
      .where((t) => !t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double averageDailySpending(AnalyticsRange range) {
    final now = DateTime.now();
    final days = now.difference(rangeStart(range)).inDays + 1;
    return days <= 0 ? 0 : expenseInRange(range) / days;
  }

  /// Category → total expense in range, sorted highest first.
  List<MapEntry<String, double>> categoryExpenses(AnalyticsRange range) {
    final map = <String, double>{};
    for (final t in transactionsInRange(range)) {
      if (!t.isIncome) map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }
}
