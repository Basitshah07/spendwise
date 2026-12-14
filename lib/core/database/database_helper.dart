import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../models/budget_model.dart';
import '../../models/savings_goal_model.dart';
import '../../models/transaction_model.dart';

/// SQLite database service for SpendWise.
///
/// Tables: users, transactions, budgets, savings_goals, savings_contributions.
/// All queries are parameterized (whereArgs) to prevent SQL injection.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final String dir = await getDatabasesPath();
    final String path = p.join(dir, 'spendwise.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            amount REAL NOT NULL CHECK(amount > 0),
            type TEXT NOT NULL CHECK(type IN ('income','expense')),
            category TEXT NOT NULL,
            payment_method TEXT NOT NULL,
            description TEXT DEFAULT '',
            transaction_date TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE budgets(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category TEXT NOT NULL,
            budget_limit REAL NOT NULL CHECK(budget_limit > 0),
            month INTEGER NOT NULL,
            year INTEGER NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE savings_goals(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            target_amount REAL NOT NULL CHECK(target_amount > 0),
            current_amount REAL NOT NULL DEFAULT 0,
            target_date TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE savings_contributions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goal_id INTEGER NOT NULL,
            amount REAL NOT NULL CHECK(amount > 0),
            contribution_date TEXT NOT NULL,
            FOREIGN KEY(goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE
          )''');
        await db.insert('users', {
          'name': 'Basit Shah',
          'email': '',
          'created_at': DateTime.now().toIso8601String(),
        });
      },
    );
  }

  // ---------------------------------------------------------------- users
  Future<void> updateUser(String name, String email) async {
    final db = await database;
    await db.update('users', {'name': name, 'email': email},
        where: 'id = ?', whereArgs: [1]);
  }

  // ---------------------------------------------------------- transactions
  Future<int> insertTransaction(TransactionModel t) async {
    final db = await database;
    return db.insert('transactions', t.toMap());
  }

  Future<List<TransactionModel>> getTransactions() async {
    final db = await database;
    final rows = await db.query('transactions',
        orderBy: 'transaction_date DESC, id DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> updateTransaction(TransactionModel t) async {
    final db = await database;
    return db
        .update('transactions', t.toMap(), where: 'id = ?', whereArgs: [t.id]);
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // --------------------------------------------------------------- budgets
  Future<int> insertBudget(BudgetModel b) async {
    final db = await database;
    return db.insert('budgets', b.toMap());
  }

  Future<List<BudgetModel>> getBudgets() async {
    final db = await database;
    final rows =
        await db.query('budgets', orderBy: 'year DESC, month DESC, id ASC');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<int> updateBudget(BudgetModel b) async {
    final db = await database;
    return db.update('budgets', b.toMap(), where: 'id = ?', whereArgs: [b.id]);
  }

  Future<int> deleteBudget(int id) async {
    final db = await database;
    return db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------- savings goals
  Future<int> insertGoal(SavingsGoalModel g) async {
    final db = await database;
    return db.insert('savings_goals', g.toMap());
  }

  Future<List<SavingsGoalModel>> getGoals() async {
    final db = await database;
    final rows = await db.query('savings_goals', orderBy: 'id ASC');
    return rows.map(SavingsGoalModel.fromMap).toList();
  }

  Future<int> updateGoal(SavingsGoalModel g) async {
    final db = await database;
    return db
        .update('savings_goals', g.toMap(), where: 'id = ?', whereArgs: [g.id]);
  }

  Future<int> deleteGoal(int id) async {
    final db = await database;
    // Contributions are removed automatically (ON DELETE CASCADE).
    return db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  /// Record a contribution and increase the goal's saved amount atomically.
  Future<void> addContribution(int goalId, double amount) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('savings_contributions', {
        'goal_id': goalId,
        'amount': amount,
        'contribution_date': DateTime.now().toIso8601String(),
      });
      await txn.rawUpdate(
        'UPDATE savings_goals SET current_amount = current_amount + ? WHERE id = ?',
        [amount, goalId],
      );
    });
  }

  Future<List<Map<String, Object?>>> getContributions(int goalId) async {
    final db = await database;
    return db.query('savings_contributions',
        where: 'goal_id = ?',
        whereArgs: [goalId],
        orderBy: 'contribution_date DESC');
  }

  // ------------------------------------------------------------- data mgmt
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('savings_contributions');
      await txn.delete('savings_goals');
      await txn.delete('budgets');
      await txn.delete('transactions');
    });
  }

  /// Pakistani demo data in PKR, dated relative to today so the dashboard
  /// and charts always look alive during the presentation.
  /// Demo rows are marked with a "[Demo]" description prefix.
  Future<void> seedDemoData() async {
    final db = await database;
    final now = DateTime.now();

    DateTime daysAgo(int d, [int hour = 13]) {
      final base = now.subtract(Duration(days: d));
      return DateTime(base.year, base.month, base.day, hour, 15);
    }

    DateTime monthsAgo(int m, int day, [int hour = 11]) =>
        DateTime(now.year, now.month - m, day, hour, 0);

    // title, amount, type, category, payment, date
    final List<List<Object>> rows = [
      // ---- income (this month + previous months for trend charts)
      ['Monthly Salary', 85000, 'income', 'Salary', 'Bank', daysAgo(9, 10)],
      [
        'Freelance Website Project',
        45000,
        'income',
        'Freelance',
        'Bank',
        daysAgo(5, 16)
      ],
      [
        'University Scholarship',
        25000,
        'income',
        'Scholarship',
        'Bank',
        daysAgo(12, 10)
      ],
      [
        'Monthly Salary',
        85000,
        'income',
        'Salary',
        'Bank',
        monthsAgo(1, 5, 10)
      ],
      [
        'Freelance Logo Design',
        18000,
        'income',
        'Freelance',
        'JazzCash',
        monthsAgo(1, 18, 15)
      ],
      [
        'Monthly Salary',
        80000,
        'income',
        'Salary',
        'Bank',
        monthsAgo(2, 5, 10)
      ],
      [
        'Monthly Salary',
        80000,
        'income',
        'Salary',
        'Bank',
        monthsAgo(3, 5, 10)
      ],
      [
        'Eid Gift from Family',
        10000,
        'income',
        'Gift',
        'Cash',
        monthsAgo(2, 20, 12)
      ],
      [
        'Monthly Salary',
        75000,
        'income',
        'Salary',
        'Bank',
        monthsAgo(4, 5, 10)
      ],
      [
        'Monthly Salary',
        75000,
        'income',
        'Salary',
        'Bank',
        monthsAgo(5, 5, 10)
      ],
      // ---- expenses: this month / recent days
      ['Chicken Biryani', 450, 'expense', 'Food', 'Cash', daysAgo(0, 14)],
      ['Chai and Snacks', 300, 'expense', 'Food', 'Cash', daysAgo(0, 18)],
      [
        'Careem Ride to University',
        650,
        'expense',
        'Transport',
        'Easypaisa',
        daysAgo(1, 9)
      ],
      [
        'Weekly Groceries',
        6850,
        'expense',
        'Food',
        'Debit Card',
        daysAgo(1, 19)
      ],
      ['Petrol', 4000, 'expense', 'Transport', 'Cash', daysAgo(2, 17)],
      ['Mobile Load', 500, 'expense', 'Bills', 'JazzCash', daysAgo(2, 12)],
      ['New Shoes', 8999, 'expense', 'Shopping', 'Debit Card', daysAgo(3, 16)],
      ['Pizza with Friends', 2400, 'expense', 'Food', 'Cash', daysAgo(3, 21)],
      ['Electricity Bill', 7350, 'expense', 'Bills', 'Bank', daysAgo(4, 11)],
      ['PTCL Internet Bill', 3499, 'expense', 'Bills', 'Bank', daysAgo(4, 11)],
      [
        'Flutter Course',
        6500,
        'expense',
        'Education',
        'Credit Card',
        daysAgo(6, 20)
      ],
      ['House Rent', 22000, 'expense', 'Rent', 'Bank', daysAgo(8, 10)],
      ['Pharmacy', 1850, 'expense', 'Health', 'Cash', daysAgo(7, 15)],
      [
        'Cinema Tickets',
        1600,
        'expense',
        'Entertainment',
        'Debit Card',
        daysAgo(6, 19)
      ],
      [
        'Books for Semester',
        3200,
        'expense',
        'Education',
        'Cash',
        daysAgo(10, 13)
      ],
      ['Burger and Fries', 950, 'expense', 'Food', 'Cash', daysAgo(5, 20)],
      // ---- expenses: previous months (trend / bar charts)
      ['House Rent', 22000, 'expense', 'Rent', 'Bank', monthsAgo(1, 6, 10)],
      [
        'Electricity Bill',
        6900,
        'expense',
        'Bills',
        'Bank',
        monthsAgo(1, 9, 11)
      ],
      [
        'Groceries',
        7200,
        'expense',
        'Food',
        'Debit Card',
        monthsAgo(1, 14, 18)
      ],
      ['Petrol', 4500, 'expense', 'Transport', 'Cash', monthsAgo(1, 16, 17)],
      [
        'Winter Jacket',
        6500,
        'expense',
        'Shopping',
        'Debit Card',
        monthsAgo(1, 21, 16)
      ],
      ['House Rent', 21000, 'expense', 'Rent', 'Bank', monthsAgo(2, 6, 10)],
      [
        'Electricity Bill',
        8100,
        'expense',
        'Bills',
        'Bank',
        monthsAgo(2, 9, 11)
      ],
      ['Groceries', 6600, 'expense', 'Food', 'Cash', monthsAgo(2, 15, 18)],
      ['Doctor Visit', 2500, 'expense', 'Health', 'Cash', monthsAgo(2, 19, 12)],
      ['House Rent', 21000, 'expense', 'Rent', 'Bank', monthsAgo(3, 6, 10)],
      [
        'Groceries',
        6100,
        'expense',
        'Food',
        'Debit Card',
        monthsAgo(3, 13, 18)
      ],
      ['Petrol', 3800, 'expense', 'Transport', 'Cash', monthsAgo(3, 17, 17)],
      ['House Rent', 20000, 'expense', 'Rent', 'Bank', monthsAgo(4, 6, 10)],
      ['Groceries', 5800, 'expense', 'Food', 'Cash', monthsAgo(4, 12, 18)],
      ['House Rent', 20000, 'expense', 'Rent', 'Bank', monthsAgo(5, 6, 10)],
      ['Groceries', 5400, 'expense', 'Food', 'Cash', monthsAgo(5, 12, 18)],
    ];

    await db.transaction((txn) async {
      for (final r in rows) {
        final date = r[5] as DateTime;
        await txn.insert('transactions', {
          'title': r[0],
          'amount': (r[1] as num).toDouble(),
          'type': r[2],
          'category': r[3],
          'payment_method': r[4],
          'description': '[Demo] Sample transaction',
          'transaction_date': date.toIso8601String(),
          'created_at': date.toIso8601String(),
          'updated_at': date.toIso8601String(),
        });
      }

      final budgets = <List<Object>>[
        ['Overall', 70000],
        ['Food', 20000],
        ['Transport', 12000],
        ['Shopping', 15000],
      ];
      for (final b in budgets) {
        await txn.insert('budgets', {
          'category': b[0],
          'budget_limit': (b[1] as num).toDouble(),
          'month': now.month,
          'year': now.year,
          'created_at': now.toIso8601String(),
        });
      }

      final laptopId = await txn.insert('savings_goals', {
        'title': 'New Laptop',
        'target_amount': 250000.0,
        'current_amount': 85000.0,
        'target_date': DateTime(now.year, now.month + 5, 1).toIso8601String(),
        'created_at': now.toIso8601String(),
      });
      final emergencyId = await txn.insert('savings_goals', {
        'title': 'Emergency Fund',
        'target_amount': 100000.0,
        'current_amount': 40000.0,
        'target_date': DateTime(now.year, now.month + 8, 1).toIso8601String(),
        'created_at': now.toIso8601String(),
      });
      for (final c in [
        [laptopId, 50000.0, 40],
        [laptopId, 35000.0, 12],
        [emergencyId, 25000.0, 55],
        [emergencyId, 15000.0, 20],
      ]) {
        await txn.insert('savings_contributions', {
          'goal_id': c[0],
          'amount': c[1],
          'contribution_date': daysAgo(c[2] as int).toIso8601String(),
        });
      }
    });
  }
}
