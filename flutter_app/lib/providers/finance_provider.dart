import 'package:flutter/material.dart';
import '../core/database/database_helper.dart';
import '../core/services/home_widget_service.dart';
import '../data/models/income_source.dart';
import '../data/models/deduction.dart';
import '../data/models/expense.dart';
import '../data/models/budget.dart';
import '../data/models/savings_goal.dart';
import '../data/models/wallet.dart';
import '../data/models/recurring_expense.dart';

class FinanceProvider extends ChangeNotifier {
  List<IncomeSource> _incomeSources = [];
  List<Deduction> _deductions = [];
  List<Expense> _expenses = [];
  List<Budget> _budgets = [];
  List<SavingsGoal> _goals = [];
  List<Wallet> _wallets = [];
  List<WalletTransfer> _transfers = [];
  List<Debt> _debts = [];
  List<RecurringExpense> _recurringExpenses = [];
  bool _loading = false;

  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  // ─── Getters ──────────────────────────────────────────────────────────────

  List<IncomeSource> get incomeSources => _incomeSources;
  List<IncomeSource> get activeIncomeSources =>
      _incomeSources.where((s) => s.isActive).toList();

  List<Deduction> get deductions => _deductions;
  List<Deduction> get activeDeductions =>
      _deductions.where((d) => d.isActive).toList();

  List<Expense> get expenses => _expenses;
  List<Expense> get currentMonthExpenses => _expenses
      .where(
        (e) => e.date.month == _selectedMonth && e.date.year == _selectedYear,
      )
      .toList();

  List<Budget> get budgets => _budgets;
  List<SavingsGoal> get goals => _goals;
  List<SavingsGoal> get activeGoals =>
      _goals.where((g) => !g.isCompleted).toList();
  List<SavingsGoal> get completedGoals =>
      _goals.where((g) => g.isCompleted).toList();
  double get totalSaved => _goals.fold(0, (s, g) => s + g.savedAmount);
  double get totalGoalTarget => _goals.fold(0, (s, g) => s + g.targetAmount);
  bool get loading => _loading;

  // ─── Wallet Getters ───────────────────────────────────────────────────────

  List<Wallet> get wallets => _wallets;
  List<Wallet> get activeWallets => _wallets.where((w) => w.isActive).toList();
  double get totalWalletBalance =>
      activeWallets.fold(0, (s, w) => s + w.balance);
  List<WalletTransfer> get transfers => _transfers;

  Wallet? getWalletById(int id) {
    try {
      return _wallets.firstWhere((w) => w.id == id);
    } catch (_) {
      return null;
    }
  }

  // ─── Debt Getters ─────────────────────────────────────────────────────────

  List<Debt> get debts => _debts;
  List<Debt> get activeDebts => _debts.where((d) => !d.isSettled).toList();
  List<Debt> get debtsOwedToMe =>
      activeDebts.where((d) => d.type == 'owed_to_me').toList();
  List<Debt> get debtsIOwe =>
      activeDebts.where((d) => d.type == 'i_owe').toList();
  double get totalOwedToMe =>
      debtsOwedToMe.fold(0, (s, d) => s + d.remainingAmount);
  double get totalIOwe => debtsIOwe.fold(0, (s, d) => s + d.remainingAmount);

  // ─── Recurring Getters ────────────────────────────────────────────────────

  List<RecurringExpense> get recurringExpenses => _recurringExpenses;
  List<RecurringExpense> get activeRecurring =>
      _recurringExpenses.where((r) => r.isActive).toList();
  double get totalRecurringMonthly =>
      activeRecurring.fold(0, (s, r) => s + r.monthlyEquivalent);

  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;

  // ─── Financial Calculations ──────────────────────────────────────────────

  double get totalMonthlyIncome =>
      activeIncomeSources.fold(0, (sum, s) => sum + s.amount);

  double get totalMonthlyDeductions {
    double total = 0;
    final income = totalMonthlyIncome;
    for (final d in activeDeductions) {
      if (d.frequency == 'monthly') {
        total += d.computeAmount(income);
      } else if (d.frequency == 'yearly') {
        total += d.computeAmount(income) / 12;
      }
    }
    return total;
  }

  double get totalCurrentMonthExpenses =>
      currentMonthExpenses.fold(0, (sum, e) => sum + e.amount);

  double get netIncome => totalMonthlyIncome - totalMonthlyDeductions;

  double get remainingBalance =>
      totalMonthlyIncome - totalMonthlyDeductions - totalCurrentMonthExpenses;

  double get deductionPercentage => totalMonthlyIncome > 0
      ? (totalMonthlyDeductions / totalMonthlyIncome) * 100
      : 0;

  double get expensePercentage => totalMonthlyIncome > 0
      ? (totalCurrentMonthExpenses / totalMonthlyIncome) * 100
      : 0;

  List<Expense> get recentExpenses => currentMonthExpenses.take(5).toList();

  // ─── Expense by Category ─────────────────────────────────────────────────

  Map<String, double> get expensesByCategory {
    final Map<String, double> result = {};
    for (final e in currentMonthExpenses) {
      result[e.category] = (result[e.category] ?? 0) + e.amount;
    }
    return result;
  }

  List<MapEntry<String, double>> get topExpenseCategories {
    final sorted = expensesByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(5).toList();
  }

  // ─── Budget Tracking ─────────────────────────────────────────────────────

  Budget? getBudgetForCategory(String category) {
    try {
      return _budgets.firstWhere(
        (b) =>
            b.category == category &&
            b.month == _selectedMonth &&
            b.year == _selectedYear,
      );
    } catch (_) {
      return null;
    }
  }

  double getSpentForCategory(String category) {
    return expensesByCategory[category] ?? 0;
  }

  double getBudgetUsagePercent(String category) {
    final budget = getBudgetForCategory(category);
    if (budget == null || budget.amount == 0) return 0;
    return (getSpentForCategory(category) / budget.amount).clamp(0, 1);
  }

  // ─── Previous Month Data ─────────────────────────────────────────────────

  int get previousMonth => _selectedMonth == 1 ? 12 : _selectedMonth - 1;
  int get previousYear =>
      _selectedMonth == 1 ? _selectedYear - 1 : _selectedYear;

  List<Expense> get previousMonthExpenses => _expenses
      .where(
        (e) => e.date.month == previousMonth && e.date.year == previousYear,
      )
      .toList();

  double get totalPreviousMonthExpenses =>
      previousMonthExpenses.fold(0, (s, e) => s + e.amount);

  Map<String, double> get previousMonthByCategory {
    final Map<String, double> result = {};
    for (final e in previousMonthExpenses) {
      result[e.category] = (result[e.category] ?? 0) + e.amount;
    }
    return result;
  }

  // ─── Load Data ───────────────────────────────────────────────────────────

  Future<void> loadData() async {
    _loading = true;
    notifyListeners();

    _incomeSources = await DatabaseHelper.instance.getIncomes();
    _deductions = await DatabaseHelper.instance.getDeductions();
    _expenses = await DatabaseHelper.instance.getExpenses();
    _budgets = await DatabaseHelper.instance.getBudgets(
      _selectedMonth,
      _selectedYear,
    );
    _goals = await DatabaseHelper.instance.getGoals();
    _wallets = await DatabaseHelper.instance.getWallets();
    _transfers = await DatabaseHelper.instance.getTransfers();
    _debts = await DatabaseHelper.instance.getDebts();
    _recurringExpenses = await DatabaseHelper.instance.getRecurringExpenses();

    _loading = false;
    notifyListeners();
    _updateHomeWidget();
  }

  Future<void> setSelectedMonth(int month, int year) async {
    _selectedMonth = month;
    _selectedYear = year;
    _budgets = await DatabaseHelper.instance.getBudgets(month, year);
    notifyListeners();
  }

  String _widgetCurrency = 'ع.د';
  void setWidgetCurrency(String sym) => _widgetCurrency = sym;

  Future<void> _updateHomeWidget() async {
    try {
      await HomeWidgetService.updateWidget(
        totalIncome: totalMonthlyIncome,
        totalExpenses: totalCurrentMonthExpenses,
        remaining: remainingBalance,
        currencySymbol: _widgetCurrency,
      );
    } catch (_) {}
  }

  // ─── Income CRUD ──────────────────────────────────────────────────────────

  Future<void> addIncome(IncomeSource src) async {
    final id = await DatabaseHelper.instance.insertIncome(src);
    _incomeSources.insert(0, src.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateIncome(IncomeSource src) async {
    await DatabaseHelper.instance.updateIncome(src);
    final idx = _incomeSources.indexWhere((s) => s.id == src.id);
    if (idx != -1) {
      _incomeSources[idx] = src;
      notifyListeners();
    }
  }

  Future<void> deleteIncome(int id) async {
    await DatabaseHelper.instance.deleteIncome(id);
    _incomeSources.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ─── Deduction CRUD ───────────────────────────────────────────────────────

  Future<void> addDeduction(Deduction d) async {
    final id = await DatabaseHelper.instance.insertDeduction(d);
    _deductions.insert(0, d.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateDeduction(Deduction d) async {
    await DatabaseHelper.instance.updateDeduction(d);
    final idx = _deductions.indexWhere((x) => x.id == d.id);
    if (idx != -1) {
      _deductions[idx] = d;
      notifyListeners();
    }
  }

  Future<void> deleteDeduction(int id) async {
    await DatabaseHelper.instance.deleteDeduction(id);
    _deductions.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  // ─── Expense CRUD ────────────────────────────────────────────────────────

  Future<void> addExpense(Expense e) async {
    final id = await DatabaseHelper.instance.insertExpense(e);
    final saved = e.copyWith(id: id);
    _expenses.insert(0, saved);
    notifyListeners();
  }

  Future<void> updateExpense(Expense e) async {
    await DatabaseHelper.instance.updateExpense(e);
    final idx = _expenses.indexWhere((x) => x.id == e.id);
    if (idx != -1) {
      _expenses[idx] = e;
      notifyListeners();
    }
  }

  Future<void> deleteExpense(int id) async {
    await DatabaseHelper.instance.deleteExpense(id);
    _expenses.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  // ─── Budget CRUD ──────────────────────────────────────────────────────────

  Future<void> addOrUpdateBudget(Budget b) async {
    final id = await DatabaseHelper.instance.insertOrReplaceBudget(b);
    final idx = _budgets.indexWhere(
      (x) => x.category == b.category && x.month == b.month && x.year == b.year,
    );
    if (idx != -1) {
      _budgets[idx] = b.copyWith(id: id);
    } else {
      _budgets.add(b.copyWith(id: id));
    }
    notifyListeners();
  }

  Future<void> deleteBudget(int id) async {
    await DatabaseHelper.instance.deleteBudget(id);
    _budgets.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  // ─── Reports Data ────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMonthlyTotals(int year) async {
    return DatabaseHelper.instance.getMonthlyTotals(year);
  }

  Map<int, double> getDailyExpensesForCurrentMonth() {
    final Map<int, double> result = {};
    for (final e in currentMonthExpenses) {
      result[e.date.day] = (result[e.date.day] ?? 0) + e.amount;
    }
    return result;
  }

  // ─── Goals CRUD ───────────────────────────────────────────────────────────

  Future<void> addGoal(SavingsGoal g) async {
    final id = await DatabaseHelper.instance.insertGoal(g);
    _goals.insert(0, g.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateGoal(SavingsGoal g) async {
    await DatabaseHelper.instance.updateGoal(g);
    final idx = _goals.indexWhere((x) => x.id == g.id);
    if (idx != -1) {
      _goals[idx] = g;
      notifyListeners();
    }
  }

  Future<void> deleteGoal(int id) async {
    await DatabaseHelper.instance.deleteGoal(id);
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  Future<void> depositToGoal(int id, double amount) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    final updated = _goals[idx].copyWith(
      savedAmount:
          (_goals[idx].savedAmount + amount).clamp(0, _goals[idx].targetAmount),
    );
    await updateGoal(updated);
  }

  Future<void> withdrawFromGoal(int id, double amount) async {
    final idx = _goals.indexWhere((g) => g.id == id);
    if (idx == -1) return;
    final updated = _goals[idx].copyWith(
      savedAmount:
          (_goals[idx].savedAmount - amount).clamp(0, _goals[idx].targetAmount),
    );
    await updateGoal(updated);
  }

  // ─── Wallet CRUD ──────────────────────────────────────────────────────────

  Future<void> addWallet(Wallet w) async {
    final id = await DatabaseHelper.instance.insertWallet(w);
    _wallets.insert(0, w.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateWallet(Wallet w) async {
    await DatabaseHelper.instance.updateWallet(w);
    final idx = _wallets.indexWhere((x) => x.id == w.id);
    if (idx != -1) {
      _wallets[idx] = w;
      notifyListeners();
    }
  }

  Future<void> deleteWallet(int id) async {
    await DatabaseHelper.instance.deleteWallet(id);
    _wallets.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  Future<void> depositToWallet(int id, double amount) async {
    final idx = _wallets.indexWhere((w) => w.id == id);
    if (idx == -1) return;
    final updated = _wallets[idx].copyWith(
      balance: _wallets[idx].balance + amount,
    );
    await updateWallet(updated);
  }

  Future<void> withdrawFromWallet(int id, double amount) async {
    final idx = _wallets.indexWhere((w) => w.id == id);
    if (idx == -1) return;
    final updated = _wallets[idx].copyWith(
      balance: _wallets[idx].balance - amount,
    );
    await updateWallet(updated);
  }

  Future<void> transferBetweenWallets(int fromId, int toId, double amount,
      {String? note}) async {
    // Withdraw from source
    await withdrawFromWallet(fromId, amount);
    // Deposit to destination
    await depositToWallet(toId, amount);
    // Record transfer
    final transfer = WalletTransfer(
      fromWalletId: fromId,
      toWalletId: toId,
      amount: amount,
      note: note,
    );
    final id = await DatabaseHelper.instance.insertTransfer(transfer);
    _transfers.insert(0, transfer.copyWith(id: id));
    notifyListeners();
  }

  // ─── Debt CRUD ────────────────────────────────────────────────────────────

  Future<void> addDebt(Debt d) async {
    final id = await DatabaseHelper.instance.insertDebt(d);
    _debts.insert(0, d.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateDebt(Debt d) async {
    await DatabaseHelper.instance.updateDebt(d);
    final idx = _debts.indexWhere((x) => x.id == d.id);
    if (idx != -1) {
      _debts[idx] = d;
      notifyListeners();
    }
  }

  Future<void> deleteDebt(int id) async {
    await DatabaseHelper.instance.deleteDebt(id);
    _debts.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  Future<void> payDebt(int id, double amount) async {
    final idx = _debts.indexWhere((d) => d.id == id);
    if (idx == -1) return;
    final debt = _debts[idx];
    final newPaid = (debt.paidAmount + amount).clamp(0.0, debt.amount);
    final updated = debt.copyWith(
      paidAmount: newPaid,
      isSettled: newPaid >= debt.amount,
    );
    await updateDebt(updated);
  }

  Future<void> settleDebt(int id) async {
    final idx = _debts.indexWhere((d) => d.id == id);
    if (idx == -1) return;
    final updated = _debts[idx].copyWith(
      paidAmount: _debts[idx].amount,
      isSettled: true,
    );
    await updateDebt(updated);
  }

  // ─── Recurring Expense CRUD ───────────────────────────────────────────────

  Future<void> addRecurring(RecurringExpense r) async {
    final id = await DatabaseHelper.instance.insertRecurring(r);
    _recurringExpenses.insert(0, r.copyWith(id: id));
    notifyListeners();
  }

  Future<void> updateRecurring(RecurringExpense r) async {
    await DatabaseHelper.instance.updateRecurring(r);
    final idx = _recurringExpenses.indexWhere((x) => x.id == r.id);
    if (idx != -1) {
      _recurringExpenses[idx] = r;
      notifyListeners();
    }
  }

  Future<void> deleteRecurring(int id) async {
    await DatabaseHelper.instance.deleteRecurring(id);
    _recurringExpenses.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  Future<void> toggleRecurring(int id) async {
    final idx = _recurringExpenses.indexWhere((r) => r.id == id);
    if (idx == -1) return;
    final updated = _recurringExpenses[idx]
        .copyWith(isActive: !_recurringExpenses[idx].isActive);
    await updateRecurring(updated);
  }

  // ─── CSV Export ───────────────────────────────────────────────────────────

  String exportExpensesToCsv() {
    final buf = StringBuffer();
    buf.writeln('العنوان,المبلغ,الفئة,التاريخ,ملاحظة');
    for (final e in _expenses) {
      final note = (e.note ?? '').replaceAll(',', ' ');
      buf.writeln(
          '${e.title},${e.amount},${e.category},${e.date.toIso8601String().split('T')[0]},$note');
    }
    return buf.toString();
  }

  String exportIncomesToCsv() {
    final buf = StringBuffer();
    buf.writeln('المصدر,المبلغ,النوع,يوم الصرف,الحالة');
    for (final s in _incomeSources) {
      buf.writeln(
          '${s.name},${s.amount},${s.typeLabel},${s.payDay},${s.isActive ? "نشط" : "موقوف"}');
    }
    return buf.toString();
  }

  String exportFullReportCsv() {
    final buf = StringBuffer();
    buf.writeln('══ تقرير فلوسك المالي ══');
    buf.writeln('');
    buf.writeln('إجمالي الدخل,$totalMonthlyIncome');
    buf.writeln('صافي الدخل,$netIncome');
    buf.writeln('إجمالي المصروفات,$totalCurrentMonthExpenses');
    buf.writeln('الرصيد المتبقي,$remainingBalance');
    buf.writeln('');
    buf.writeln('══ المصروفات ══');
    buf.writeln(exportExpensesToCsv());
    buf.writeln('══ مصادر الدخل ══');
    buf.writeln(exportIncomesToCsv());
    return buf.toString();
  }
}
