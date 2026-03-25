import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../data/models/income_source.dart';
import '../../data/models/deduction.dart';
import '../../data/models/expense.dart';
import '../../data/models/budget.dart';
import '../../data/models/savings_goal.dart';
import '../../data/models/wallet.dart';
import '../../data/models/recurring_expense.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _db;

  // ─── In-memory store for web ──────────────────────────────────────────────
  final List<IncomeSource> _webIncomes = [];
  final List<Deduction> _webDeductions = [];
  final List<Expense> _webExpenses = [];
  final List<Budget> _webBudgets = [];
  final List<SavingsGoal> _webGoals = [];
  final List<Wallet> _webWallets = [];
  final List<WalletTransfer> _webTransfers = [];
  final List<Debt> _webDebts = [];
  final List<RecurringExpense> _webRecurring = [];
  int _webIdCounter = 1;

  Future<Database> get database async {
    if (kIsWeb) throw UnsupportedError('SQLite not supported on web');
    return _db ??= await _initDb();
  }

  Future<void> init() async {
    if (!kIsWeb) await database;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'flossk.db');

    return openDatabase(path,
        version: 3, onCreate: _onCreate, onUpgrade: _onUpgrade);
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE income_sources (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        name        TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        currency    TEXT    NOT NULL DEFAULT 'SAR',
        pay_day     INTEGER NOT NULL DEFAULT 1,
        type        TEXT    NOT NULL DEFAULT 'salary',
        is_active   INTEGER NOT NULL DEFAULT 1,
        created_at  TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE deductions (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        name        TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        amount_type TEXT    NOT NULL DEFAULT 'fixed',
        category    TEXT    NOT NULL DEFAULT 'أخرى',
        deduct_day  INTEGER NOT NULL DEFAULT 1,
        frequency   TEXT    NOT NULL DEFAULT 'monthly',
        is_active   INTEGER NOT NULL DEFAULT 1,
        created_at  TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        title           TEXT    NOT NULL,
        amount          REAL    NOT NULL,
        category        TEXT    NOT NULL,
        date            TEXT    NOT NULL,
        note            TEXT,
        attachment_path TEXT,
        created_at      TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        category    TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        month       INTEGER NOT NULL,
        year        INTEGER NOT NULL,
        created_at  TEXT    NOT NULL,
        UNIQUE(category, month, year)
      )
    ''');

    await _createWalletTables(db);
    await _createRecurringTable(db);
  }

  Future<void> _createRecurringTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_expenses (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        category    TEXT    NOT NULL DEFAULT 'أخرى',
        frequency   TEXT    NOT NULL DEFAULT 'monthly',
        is_active   INTEGER NOT NULL DEFAULT 1,
        start_date  TEXT    NOT NULL,
        created_at  TEXT    NOT NULL
      )
    ''');
  }

  Future<void> _createWalletTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS wallets (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        name        TEXT    NOT NULL,
        type        TEXT    NOT NULL DEFAULT 'wallet',
        balance     REAL    NOT NULL DEFAULT 0,
        icon        TEXT    NOT NULL DEFAULT '💰',
        color       TEXT    NOT NULL DEFAULT '#2563EB',
        is_active   INTEGER NOT NULL DEFAULT 1,
        created_at  TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS wallet_transfers (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        from_wallet_id  INTEGER NOT NULL,
        to_wallet_id    INTEGER NOT NULL,
        amount          REAL    NOT NULL,
        note            TEXT,
        date            TEXT    NOT NULL,
        created_at      TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS debts (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        person_name TEXT    NOT NULL,
        amount      REAL    NOT NULL,
        paid_amount REAL    NOT NULL DEFAULT 0,
        type        TEXT    NOT NULL DEFAULT 'i_owe',
        note        TEXT,
        due_date    TEXT,
        is_settled  INTEGER NOT NULL DEFAULT 0,
        created_at  TEXT    NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createWalletTables(db);
    }
    if (oldVersion < 3) {
      await _createRecurringTable(db);
    }
  }

  // ─── Income ──────────────────────────────────────────────────────────────

  Future<int> insertIncome(IncomeSource src) async {
    if (kIsWeb) {
      final newSrc = src.copyWith(id: _webIdCounter++);
      _webIncomes.add(newSrc);
      return newSrc.id!;
    }
    final db = await database;
    return db.insert('income_sources', src.toMap());
  }

  Future<List<IncomeSource>> getIncomes() async {
    if (kIsWeb) return List.from(_webIncomes.reversed);
    final db = await database;
    final rows = await db.query('income_sources', orderBy: 'created_at DESC');
    return rows.map(IncomeSource.fromMap).toList();
  }

  Future<void> updateIncome(IncomeSource src) async {
    if (kIsWeb) {
      final i = _webIncomes.indexWhere((e) => e.id == src.id);
      if (i != -1) _webIncomes[i] = src;
      return;
    }
    final db = await database;
    await db.update('income_sources', src.toMap(),
        where: 'id = ?', whereArgs: [src.id]);
  }

  Future<void> deleteIncome(int id) async {
    if (kIsWeb) {
      _webIncomes.removeWhere((e) => e.id == id);
      return;
    }
    final db = await database;
    await db.delete('income_sources', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Deductions ───────────────────────────────────────────────────────────

  Future<int> insertDeduction(Deduction d) async {
    if (kIsWeb) {
      final newD = d.copyWith(id: _webIdCounter++);
      _webDeductions.add(newD);
      return newD.id!;
    }
    final db = await database;
    return db.insert('deductions', d.toMap());
  }

  Future<List<Deduction>> getDeductions() async {
    if (kIsWeb) return List.from(_webDeductions.reversed);
    final db = await database;
    final rows = await db.query('deductions', orderBy: 'created_at DESC');
    return rows.map(Deduction.fromMap).toList();
  }

  Future<void> updateDeduction(Deduction d) async {
    if (kIsWeb) {
      final i = _webDeductions.indexWhere((e) => e.id == d.id);
      if (i != -1) _webDeductions[i] = d;
      return;
    }
    final db = await database;
    await db
        .update('deductions', d.toMap(), where: 'id = ?', whereArgs: [d.id]);
  }

  Future<void> deleteDeduction(int id) async {
    if (kIsWeb) {
      _webDeductions.removeWhere((e) => e.id == id);
      return;
    }
    final db = await database;
    await db.delete('deductions', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Expenses ────────────────────────────────────────────────────────────

  Future<int> insertExpense(Expense e) async {
    if (kIsWeb) {
      final newE = e.copyWith(id: _webIdCounter++);
      _webExpenses.add(newE);
      return newE.id!;
    }
    final db = await database;
    return db.insert('expenses', e.toMap());
  }

  Future<List<Expense>> getExpenses({int? month, int? year}) async {
    if (kIsWeb) {
      if (month != null && year != null) {
        return _webExpenses
            .where((e) => e.date.month == month && e.date.year == year)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
      }
      return List.from(_webExpenses.reversed);
    }
    final db = await database;
    if (month != null && year != null) {
      final start = DateTime(year, month, 1).toIso8601String();
      final end = DateTime(year, month + 1, 1).toIso8601String();
      final rows = await db.query(
        'expenses',
        where: 'date >= ? AND date < ?',
        whereArgs: [start, end],
        orderBy: 'date DESC',
      );
      return rows.map(Expense.fromMap).toList();
    }
    final rows = await db.query('expenses', orderBy: 'date DESC');
    return rows.map(Expense.fromMap).toList();
  }

  Future<void> updateExpense(Expense e) async {
    if (kIsWeb) {
      final i = _webExpenses.indexWhere((x) => x.id == e.id);
      if (i != -1) _webExpenses[i] = e;
      return;
    }
    final db = await database;
    await db.update('expenses', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  }

  Future<void> deleteExpense(int id) async {
    if (kIsWeb) {
      _webExpenses.removeWhere((e) => e.id == id);
      return;
    }
    final db = await database;
    await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, double>> getExpensesByCategory(int month, int year) async {
    final expenses = await getExpenses(month: month, year: year);
    final Map<String, double> result = {};
    for (final e in expenses) {
      result[e.category] = (result[e.category] ?? 0) + e.amount;
    }
    return result;
  }

  Future<Map<int, double>> getDailyExpenses(int month, int year) async {
    final expenses = await getExpenses(month: month, year: year);
    final Map<int, double> result = {};
    for (final e in expenses) {
      result[e.date.day] = (result[e.date.day] ?? 0) + e.amount;
    }
    return result;
  }

  // ─── Budgets ─────────────────────────────────────────────────────────────

  Future<int> insertOrReplaceBudget(Budget b) async {
    if (kIsWeb) {
      final i = _webBudgets.indexWhere(
        (x) =>
            x.category == b.category && x.month == b.month && x.year == b.year,
      );
      if (i != -1) {
        _webBudgets[i] = b.copyWith(id: _webBudgets[i].id);
        return _webBudgets[i].id!;
      }
      final newB = b.copyWith(id: _webIdCounter++);
      _webBudgets.add(newB);
      return newB.id!;
    }
    final db = await database;
    return db.insert('budgets', b.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Budget>> getBudgets(int month, int year) async {
    if (kIsWeb) {
      return _webBudgets
          .where((b) => b.month == month && b.year == year)
          .toList();
    }
    final db = await database;
    final rows = await db.query(
      'budgets',
      where: 'month = ? AND year = ?',
      whereArgs: [month, year],
    );
    return rows.map(Budget.fromMap).toList();
  }

  Future<void> deleteBudget(int id) async {
    if (kIsWeb) {
      _webBudgets.removeWhere((b) => b.id == id);
      return;
    }
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Reports ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMonthlyTotals(int year) async {
    final result = <Map<String, dynamic>>[];
    for (int m = 1; m <= 12; m++) {
      final expenses = await getExpenses(month: m, year: year);
      final total = expenses.fold<double>(0, (s, e) => s + e.amount);
      result.add({'month': m, 'total': total});
    }
    return result;
  }

  // ─── Savings Goals ────────────────────────────────────────────────────────

  Future<int> insertGoal(SavingsGoal g) async {
    if (kIsWeb) {
      final newG = g.copyWith(id: _webIdCounter++);
      _webGoals.add(newG);
      return newG.id!;
    }
    final db = await database;
    return db.insert('savings_goals', g.toMap());
  }

  Future<List<SavingsGoal>> getGoals() async {
    if (kIsWeb) return List.from(_webGoals.reversed);
    final db = await database;
    final rows = await db.query('savings_goals', orderBy: 'created_at DESC');
    return rows.map(SavingsGoal.fromMap).toList();
  }

  Future<void> updateGoal(SavingsGoal g) async {
    if (kIsWeb) {
      final i = _webGoals.indexWhere((x) => x.id == g.id);
      if (i != -1) _webGoals[i] = g;
      return;
    }
    final db = await database;
    await db
        .update('savings_goals', g.toMap(), where: 'id = ?', whereArgs: [g.id]);
  }

  Future<void> deleteGoal(int id) async {
    if (kIsWeb) {
      _webGoals.removeWhere((g) => g.id == id);
      return;
    }
    final db = await database;
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Wallets ──────────────────────────────────────────────────────────────

  Future<int> insertWallet(Wallet w) async {
    if (kIsWeb) {
      final newW = w.copyWith(id: _webIdCounter++);
      _webWallets.add(newW);
      return newW.id!;
    }
    final db = await database;
    return db.insert('wallets', w.toMap());
  }

  Future<List<Wallet>> getWallets() async {
    if (kIsWeb) return List.from(_webWallets.reversed);
    final db = await database;
    final rows = await db.query('wallets', orderBy: 'created_at DESC');
    return rows.map(Wallet.fromMap).toList();
  }

  Future<void> updateWallet(Wallet w) async {
    if (kIsWeb) {
      final i = _webWallets.indexWhere((x) => x.id == w.id);
      if (i != -1) _webWallets[i] = w;
      return;
    }
    final db = await database;
    await db.update('wallets', w.toMap(), where: 'id = ?', whereArgs: [w.id]);
  }

  Future<void> deleteWallet(int id) async {
    if (kIsWeb) {
      _webWallets.removeWhere((w) => w.id == id);
      return;
    }
    final db = await database;
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Wallet Transfers ─────────────────────────────────────────────────────

  Future<int> insertTransfer(WalletTransfer t) async {
    if (kIsWeb) {
      final newT = t.copyWith(id: _webIdCounter++);
      _webTransfers.add(newT);
      return newT.id!;
    }
    final db = await database;
    return db.insert('wallet_transfers', t.toMap());
  }

  Future<List<WalletTransfer>> getTransfers() async {
    if (kIsWeb) return List.from(_webTransfers.reversed);
    final db = await database;
    final rows = await db.query('wallet_transfers', orderBy: 'date DESC');
    return rows.map(WalletTransfer.fromMap).toList();
  }

  Future<void> deleteTransfer(int id) async {
    if (kIsWeb) {
      _webTransfers.removeWhere((t) => t.id == id);
      return;
    }
    final db = await database;
    await db.delete('wallet_transfers', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Debts ────────────────────────────────────────────────────────────────

  Future<int> insertDebt(Debt d) async {
    if (kIsWeb) {
      final newD = d.copyWith(id: _webIdCounter++);
      _webDebts.add(newD);
      return newD.id!;
    }
    final db = await database;
    return db.insert('debts', d.toMap());
  }

  Future<List<Debt>> getDebts() async {
    if (kIsWeb) return List.from(_webDebts.reversed);
    final db = await database;
    final rows = await db.query('debts', orderBy: 'created_at DESC');
    return rows.map(Debt.fromMap).toList();
  }

  Future<void> updateDebt(Debt d) async {
    if (kIsWeb) {
      final i = _webDebts.indexWhere((x) => x.id == d.id);
      if (i != -1) _webDebts[i] = d;
      return;
    }
    final db = await database;
    await db.update('debts', d.toMap(), where: 'id = ?', whereArgs: [d.id]);
  }

  Future<void> deleteDebt(int id) async {
    if (kIsWeb) {
      _webDebts.removeWhere((d) => d.id == id);
      return;
    }
    final db = await database;
    await db.delete('debts', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Recurring Expenses ───────────────────────────────────────────────────

  Future<int> insertRecurring(RecurringExpense r) async {
    if (kIsWeb) {
      final newR = r.copyWith(id: _webIdCounter++);
      _webRecurring.add(newR);
      return newR.id!;
    }
    final db = await database;
    return db.insert('recurring_expenses', r.toMap());
  }

  Future<List<RecurringExpense>> getRecurringExpenses() async {
    if (kIsWeb) return List.from(_webRecurring.reversed);
    final db = await database;
    final rows =
        await db.query('recurring_expenses', orderBy: 'created_at DESC');
    return rows.map(RecurringExpense.fromMap).toList();
  }

  Future<void> updateRecurring(RecurringExpense r) async {
    if (kIsWeb) {
      final i = _webRecurring.indexWhere((e) => e.id == r.id);
      if (i != -1) _webRecurring[i] = r;
      return;
    }
    final db = await database;
    await db.update('recurring_expenses', r.toMap(),
        where: 'id = ?', whereArgs: [r.id]);
  }

  Future<void> deleteRecurring(int id) async {
    if (kIsWeb) {
      _webRecurring.removeWhere((r) => r.id == id);
      return;
    }
    final db = await database;
    await db.delete('recurring_expenses', where: 'id = ?', whereArgs: [id]);
  }

  // ─── Backup / Restore ────────────────────────────────────────────────────

  Future<Map<String, dynamic>> exportAllData() async {
    return {
      'income_sources': (await getIncomes()).map((e) => e.toMap()).toList(),
      'deductions': (await getDeductions()).map((e) => e.toMap()).toList(),
      'expenses': (await getExpenses()).map((e) => e.toMap()).toList(),
      'goals': (await getGoals()).map((e) => e.toMap()).toList(),
      'wallets': (await getWallets()).map((e) => e.toMap()).toList(),
      'transfers': (await getTransfers()).map((e) => e.toMap()).toList(),
      'debts': (await getDebts()).map((e) => e.toMap()).toList(),
      'recurring_expenses':
          (await getRecurringExpenses()).map((e) => e.toMap()).toList(),
      'export_date': DateTime.now().toIso8601String(),
      'version': 3,
    };
  }

  Future<void> importAllData(Map<String, dynamic> data) async {
    // Import wallets
    for (final m in (data['wallets'] as List? ?? [])) {
      final w = Wallet.fromMap(Map<String, dynamic>.from(m));
      await insertWallet(w);
    }
    // Import debts
    for (final m in (data['debts'] as List? ?? [])) {
      final d = Debt.fromMap(Map<String, dynamic>.from(m));
      await insertDebt(d);
    }
    // Import incomes
    for (final m in (data['income_sources'] as List? ?? [])) {
      final s = IncomeSource.fromMap(Map<String, dynamic>.from(m));
      await insertIncome(s);
    }
    // Import deductions
    for (final m in (data['deductions'] as List? ?? [])) {
      final d = Deduction.fromMap(Map<String, dynamic>.from(m));
      await insertDeduction(d);
    }
    // Import expenses
    for (final m in (data['expenses'] as List? ?? [])) {
      final e = Expense.fromMap(Map<String, dynamic>.from(m));
      await insertExpense(e);
    }
    // Import goals
    for (final m in (data['goals'] as List? ?? [])) {
      final g = SavingsGoal.fromMap(Map<String, dynamic>.from(m));
      await insertGoal(g);
    }
    // Import recurring expenses
    for (final m in (data['recurring_expenses'] as List? ?? [])) {
      final r = RecurringExpense.fromMap(Map<String, dynamic>.from(m));
      await insertRecurring(r);
    }
  }
}
