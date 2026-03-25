import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense.dart';
import '../expenses/add_expense_screen.dart';
import '../income/income_screen.dart';
import '../budget/budget_screen.dart';
import '../deductions/deductions_screen.dart';
import '../settings/settings_screen.dart';
import '../goals/goals_screen.dart';
import '../../../data/models/savings_goal.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
              child: _HeroCard(finance: finance, sym: sym, isDark: isDark)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _FinanceSummaryRow(finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 22),
                _TodaySpendingCard(finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 16),
                _YesterdayComparisonCard(
                    finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 16),
                _WeeklyMiniChart(finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 16),
                _WeeklyComparisonCard(
                    finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 22),
                _QuickActions(),
                const SizedBox(height: 22),
                _SmartAlertsCard(finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 22),
                _FinancialInsightsCard(
                    finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 22),
                if (finance.goals.isNotEmpty) ...[
                  _GoalsSummaryCard(finance: finance, sym: sym, isDark: isDark),
                  const SizedBox(height: 22),
                ],
                if (finance.budgets.isNotEmpty) ...[
                  _BudgetCard(finance: finance, sym: sym, isDark: isDark),
                  const SizedBox(height: 22),
                ],
                _RecentExpensesSection(
                    finance: finance, sym: sym, isDark: isDark),
                const SizedBox(height: 100),
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_fab',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('مصروف جديد'),
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
    );
  }
}

// ─── Hero Card ────────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _HeroCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final remaining = finance.remainingBalance;
    final progress = finance.totalMonthlyIncome > 0
        ? (remaining / finance.totalMonthlyIncome).clamp(0.0, 1.0)
        : 0.0;
    final isNeg = remaining < 0;
    final isWarn = !isNeg && remaining < finance.totalMonthlyIncome * 0.2;
    final statusColor = isNeg
        ? AppColors.errorLight
        : isWarn
            ? AppColors.warningLight
            : AppColors.accent;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Decorative circles
            Positioned(
                top: -30,
                left: -40,
                child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.04)))),
            Positioned(
                bottom: 10,
                right: -30,
                child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05)))),
            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_greeting(),
                                style: const TextStyle(
                                    color: Colors.white60, fontSize: 13)),
                            const SizedBox(height: 2),
                            Row(children: [
                              const Text('فلوسك',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.accent.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                      color: AppColors.accent
                                          .withValues(alpha: 0.4)),
                                ),
                                child: const Text('PRO',
                                    style: TextStyle(
                                        color: AppColors.accent,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800)),
                              ),
                            ]),
                          ]),
                      Row(children: [
                        _TopBtn(
                            icon: Icons.notifications_outlined, onTap: () {}),
                        const SizedBox(width: 8),
                        _TopBtn(
                            icon: Icons.settings_outlined,
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const SettingsScreen()))),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 22),
                  // Balance card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18)),
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('الرصيد المتبقي',
                                    style: TextStyle(
                                        color: Colors.white60,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500)),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color:
                                            statusColor.withValues(alpha: 0.5)),
                                  ),
                                  child: Text(
                                    isNeg
                                        ? 'تجاوز الميزانية!'
                                        : isWarn
                                            ? 'تنبيه: رصيد منخفض'
                                            : '${(progress * 100).toStringAsFixed(0)}% متبقٍ',
                                    style: TextStyle(
                                        color: statusColor,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ]),
                          const SizedBox(height: 6),
                          Text(
                            Formatters.currency(remaining, symbol: sym),
                            style: TextStyle(
                              color:
                                  isNeg ? AppColors.errorLight : Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: isNeg ? 1.0 : progress,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.15),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(statusColor),
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _BalanceStat(
                                    label: 'الدخل',
                                    value: Formatters.currencyCompact(
                                        finance.totalMonthlyIncome,
                                        symbol: sym),
                                    color: AppColors.accent),
                                _BalanceStat(
                                    label: 'الخصومات',
                                    value: Formatters.currencyCompact(
                                        finance.totalMonthlyDeductions,
                                        symbol: sym),
                                    color: AppColors.warningLight),
                                _BalanceStat(
                                    label: 'المصروف',
                                    value: Formatters.currencyCompact(
                                        finance.totalCurrentMonthExpenses,
                                        symbol: sym),
                                    color: AppColors.errorLight),
                              ]),
                        ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'ليلة طيبة 🌙';
    if (h < 12) return 'صباح الخير ☀️';
    if (h < 17) return 'مساء الخير 🌤';
    return 'مساء النور 🌙';
  }
}

class _BalanceStat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _BalanceStat(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
    ]);
  }
}

class _TopBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _TopBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      );
}

// ─── Finance Summary ──────────────────────────────────────────────────────────

class _FinanceSummaryRow extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _FinanceSummaryRow(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
          child: _SummaryCard(
              label: 'صافي الراتب',
              value: Formatters.currency(finance.netIncome, symbol: sym),
              icon: Icons.account_balance_wallet_rounded,
              colors: AppColors.incomeGradient,
              isDark: isDark)),
      const SizedBox(width: 10),
      Expanded(
          child: _SummaryCard(
              label: 'نسبة الإنفاق',
              value: '${finance.expensePercentage.toStringAsFixed(0)}%',
              icon: Icons.donut_large_rounded,
              colors: AppColors.expenseGradient,
              isDark: isDark)),
      const SizedBox(width: 10),
      Expanded(
          child: _SummaryCard(
              label: 'عمليات الشهر',
              value: '${finance.currentMonthExpenses.length}',
              icon: Icons.receipt_long_rounded,
              colors: AppColors.balanceGradient,
              isDark: isDark)),
    ]);
  }
}

class _SummaryCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final List<Color> colors;
  final bool isDark;
  const _SummaryCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.colors,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: colors[0].withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(height: 10),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(
                fontSize: 10,
                color: AppColors.textHint,
                fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

// ─── Quick Actions ────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _SectionTitle(title: 'إجراءات سريعة', isDark: isDark),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: _QAction(
                icon: Icons.add_card_rounded,
                label: 'مصروف جديد',
                color: AppColors.errorLight,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AddExpenseScreen())))),
        const SizedBox(width: 10),
        Expanded(
            child: _QAction(
                icon: Icons.savings_rounded,
                label: 'مصادر الدخل',
                color: AppColors.accent,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const IncomeScreen())))),
        const SizedBox(width: 10),
        Expanded(
            child: _QAction(
                icon: Icons.bar_chart_rounded,
                label: 'الميزانية',
                color: AppColors.primary,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const BudgetScreen())))),
        const SizedBox(width: 10),
        Expanded(
            child: _QAction(
                icon: Icons.account_balance_rounded,
                label: 'الخصومات',
                color: AppColors.warningLight,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DeductionsScreen())))),
      ]),
    ]);
  }
}

class _QAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QAction(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 3))
          ],
        ),
        child: Column(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 7),
          Text(label,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white70 : AppColors.textPrimary),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

// ─── Budget Overview Card ─────────────────────────────────────────────────────

class _BudgetCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _BudgetCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final totalBudget = finance.budgets.fold(0.0, (s, b) => s + b.amount);
    final spent = finance.totalCurrentMonthExpenses;
    final remaining = (totalBudget - spent).clamp(0.0, double.infinity);
    final progress =
        totalBudget > 0 ? (spent / totalBudget).clamp(0.0, 1.0) : 0.0;
    final overBudget = spent > totalBudget && totalBudget > 0;
    final progressColor = overBudget
        ? AppColors.errorLight
        : progress > 0.75
            ? AppColors.warningLight
            : AppColors.accent;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    gradient:
                        const LinearGradient(colors: AppColors.balanceGradient),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.pie_chart_rounded,
                    color: Colors.white, size: 20)),
            const SizedBox(width: 10),
            Text('الميزانية الشهرية',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.textPrimary)),
          ]),
          TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BudgetScreen())),
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
            label: const Text('التفاصيل'),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          _BudgetMini(
              label: 'الميزانية',
              value: Formatters.currencyCompact(totalBudget, symbol: sym),
              color: AppColors.primary),
          _BudgetMini(
              label: 'المصروف',
              value: Formatters.currencyCompact(spent, symbol: sym),
              color: AppColors.errorLight),
          _BudgetMini(
              label: 'المتبقي',
              value: Formatters.currencyCompact(remaining, symbol: sym),
              color: AppColors.accent),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                minHeight: 10),
          )),
          const SizedBox(width: 10),
          Text('${(progress * 100).toStringAsFixed(0)}%',
              style: TextStyle(
                  color: progressColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
        ]),
      ]),
    );
  }
}

class _BudgetMini extends StatelessWidget {
  final String label, value;
  final Color color;
  const _BudgetMini(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ]),
      );
}

// ─── Recent Expenses ──────────────────────────────────────────────────────────

class _RecentExpensesSection extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _RecentExpensesSection(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        _SectionTitle(title: 'آخر المصروفات', isDark: isDark),
        TextButton(
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
          child: const Text('عرض الكل', style: TextStyle(fontSize: 13)),
        ),
      ]),
      const SizedBox(height: 10),
      if (finance.loading)
        const Center(
            child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator()))
      else if (finance.recentExpenses.isEmpty)
        _EmptyState(isDark: isDark)
      else
        ...finance.recentExpenses
            .map((e) => _ExpenseTile(expense: e, symbol: sym, isDark: isDark)),
    ]);
  }
}

class _EmptyState extends StatelessWidget {
  final bool isDark;
  const _EmptyState({required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.grey.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.grey.withValues(alpha: 0.10)),
      ),
      child: Column(children: [
        Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                gradient:
                    const LinearGradient(colors: AppColors.balanceGradient),
                borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.receipt_long_rounded,
                size: 36, color: Colors.white)),
        const SizedBox(height: 14),
        Text('لا مصروفات بعد',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isDark ? Colors.white : AppColors.textPrimary)),
        const SizedBox(height: 6),
        const Text('اضغط على "مصروف جديد" لتسجيل أول مصروف لك',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
            textAlign: TextAlign.center),
      ]),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  final Expense expense;
  final String symbol;
  final bool isDark;
  const _ExpenseTile(
      {required this.expense, required this.symbol, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final cat = Expense.predefinedCategories.firstWhere(
      (c) => c['name'] == expense.category,
      orElse: () =>
          {'name': expense.category, 'icon': '📌', 'color': 0xFF78716C},
    );
    final color = Color(cat['color'] as int);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14)),
          child: Center(
              child: Text(cat['icon'] as String,
                  style: const TextStyle(fontSize: 22))),
        ),
        title: Text(expense.title,
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: isDark ? Colors.white : AppColors.textPrimary)),
        subtitle: Text(
            '${expense.category} • ${Formatters.relativeDate(expense.date)}',
            style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white38 : AppColors.textSecondary)),
        trailing: Text(Formatters.currency(expense.amount, symbol: symbol),
            style: const TextStyle(
                color: AppColors.errorLight,
                fontWeight: FontWeight.w800,
                fontSize: 15)),
      ),
    );
  }
}

// ─── Goals Summary Card ──────────────────────────────────────────────────────

class _GoalsSummaryCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _GoalsSummaryCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final totalSaved = finance.totalSaved;
    final totalTarget = finance.totalGoalTarget;
    final progress =
        totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;
    final activeGoals = finance.activeGoals;
    final topGoals = activeGoals.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF9C55F5)]),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.savings_rounded,
                    color: Colors.white, size: 20)),
            const SizedBox(width: 10),
            Text('أهداف الادخار',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.textPrimary)),
          ]),
          TextButton.icon(
            onPressed: () {
              // Navigate to goals tab (index 2 in main nav)
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const GoalsScreen()));
            },
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
            label: const Text('عرض الكل'),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4)),
          ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _GoalMini(
              label: 'تم توفيره',
              value: Formatters.currencyCompact(totalSaved, symbol: sym),
              color: AppColors.accent),
          _GoalMini(
              label: 'الهدف الكلي',
              value: Formatters.currencyCompact(totalTarget, symbol: sym),
              color: const Color(0xFF6C63FF)),
          _GoalMini(
              label: 'الأهداف النشطة',
              value: '${activeGoals.length}',
              color: AppColors.warningLight),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.withValues(alpha: 0.12),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
                minHeight: 10),
          )),
          const SizedBox(width: 10),
          Text('${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(
                  color: Color(0xFF6C63FF),
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
        ]),
        if (topGoals.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          ...topGoals.map(
              (goal) => _MiniGoalRow(goal: goal, sym: sym, isDark: isDark)),
        ],
      ]),
    );
  }
}

class _GoalMini extends StatelessWidget {
  final String label, value;
  final Color color;
  const _GoalMini(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ]),
      );
}

class _MiniGoalRow extends StatelessWidget {
  final SavingsGoal goal;
  final String sym;
  final bool isDark;
  const _MiniGoalRow(
      {required this.goal, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final progress = goal.progressPercent.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Text(goal.icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(goal.name,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.textPrimary)),
            Text('${(progress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6C63FF))),
          ]),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.withValues(alpha: 0.12),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF6C63FF)),
                minHeight: 6),
          ),
          const SizedBox(height: 3),
          Text(
              '${Formatters.currencyCompact(goal.savedAmount, symbol: sym)} من ${Formatters.currencyCompact(goal.targetAmount, symbol: sym)}',
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ])),
      ]),
    );
  }
}

// ─── Today's Spending Card ────────────────────────────────────────────────────

class _TodaySpendingCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _TodaySpendingCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayExpenses = finance.currentMonthExpenses
        .where((e) =>
            e.date.year == today.year &&
            e.date.month == today.month &&
            e.date.day == today.day)
        .toList();
    final todayTotal = todayExpenses.fold(0.0, (s, e) => s + e.amount);
    final dailyAvg = finance.currentMonthExpenses.isEmpty
        ? 0.0
        : finance.totalCurrentMonthExpenses / today.day;
    final isAboveAvg = todayTotal > dailyAvg && dailyAvg > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isAboveAvg
                    ? [const Color(0xFFEF4444), const Color(0xFFEC4899)]
                    : [const Color(0xFF22C55E), const Color(0xFF10B981)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              isAboveAvg
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مصروفات اليوم',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white54 : AppColors.textHint)),
                const SizedBox(height: 2),
                Text(
                  Formatters.currency(todayTotal, symbol: sym),
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isAboveAvg
                      ? AppColors.errorLight.withValues(alpha: 0.1)
                      : AppColors.successLight.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAboveAvg ? 'أكثر من المعتاد' : 'أقل من المعتاد',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isAboveAvg
                          ? AppColors.errorLight
                          : AppColors.successLight),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${todayExpenses.length} عملية',
                style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white38 : AppColors.textHint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Weekly Mini Chart ────────────────────────────────────────────────────────

class _WeeklyMiniChart extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _WeeklyMiniChart(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final days = <DateTime>[];
    final amounts = <double>[];
    for (int i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      days.add(d);
      final dayTotal = finance.expenses
          .where((e) =>
              e.date.year == d.year &&
              e.date.month == d.month &&
              e.date.day == d.day)
          .fold(0.0, (s, e) => s + e.amount);
      amounts.add(dayTotal);
    }
    final maxVal = amounts.fold(0.0, (m, v) => v > m ? v : m);
    final weekTotal = amounts.fold(0.0, (s, v) => s + v);

    const dayNames = ['أحد', 'إثن', 'ثلث', 'أرب', 'خمس', 'جمع', 'سبت'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
                        borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.bar_chart_rounded,
                        color: Colors.white, size: 18)),
                const SizedBox(width: 10),
                Text('آخر 7 أيام',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.textPrimary)),
              ]),
              Text(
                Formatters.currency(weekTotal, symbol: sym),
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: BarChart(
              BarChartData(
                maxY: maxVal <= 0 ? 100 : maxVal * 1.2,
                barGroups: List.generate(7, (i) {
                  final isToday = i == 6;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: amounts[i],
                        width: 20,
                        borderRadius: BorderRadius.circular(6),
                        gradient: isToday
                            ? const LinearGradient(
                                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              )
                            : LinearGradient(
                                colors: [
                                  AppColors.primary.withValues(alpha: 0.4),
                                  AppColors.primary.withValues(alpha: 0.2),
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                      ),
                    ],
                  );
                }),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx > 6) return const SizedBox();
                        final dow = days[idx].weekday % 7;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            dayNames[dow],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight:
                                  idx == 6 ? FontWeight.w800 : FontWeight.w400,
                              color: idx == 6
                                  ? AppColors.primary
                                  : AppColors.textHint,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Smart Alerts Card ────────────────────────────────────────────────────────

class _SmartAlertsCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _SmartAlertsCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final alerts = <_AlertItem>[];

    // Budget overrun alerts
    for (final b in finance.budgets) {
      final spent = finance.getSpentForCategory(b.category);
      final pct = b.amount > 0 ? spent / b.amount : 0.0;
      if (pct >= 1.0) {
        alerts.add(_AlertItem(
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFEF4444),
          title: 'تجاوزت ميزانية "${b.category}"',
          subtitle:
              'صرفت ${Formatters.currency(spent, symbol: sym)} من ${Formatters.currency(b.amount, symbol: sym)}',
        ));
      } else if (pct >= 0.8) {
        alerts.add(_AlertItem(
          icon: Icons.info_outline_rounded,
          color: const Color(0xFFF59E0B),
          title: 'ميزانية "${b.category}" على وشك النفاد',
          subtitle:
              'متبقي ${Formatters.currency(b.amount - spent, symbol: sym)} فقط',
        ));
      }
    }

    // Savings ratio
    if (finance.totalMonthlyIncome > 0) {
      final savingsRatio =
          finance.remainingBalance / finance.totalMonthlyIncome;
      if (savingsRatio < 0) {
        alerts.add(const _AlertItem(
          icon: Icons.dangerous_rounded,
          color: Color(0xFFEF4444),
          title: 'مصاريفك تجاوزت دخلك!',
          subtitle: 'حاول تقليل المصاريف غير الضرورية',
        ));
      } else if (savingsRatio < 0.1) {
        alerts.add(_AlertItem(
          icon: Icons.savings_outlined,
          color: const Color(0xFFF59E0B),
          title:
              'نسبة الادخار منخفضة (${(savingsRatio * 100).toStringAsFixed(0)}%)',
          subtitle: 'حاول توفير 20% على الأقل من دخلك',
        ));
      } else if (savingsRatio >= 0.2) {
        alerts.add(_AlertItem(
          icon: Icons.emoji_events_rounded,
          color: const Color(0xFF22C55E),
          title:
              'ممتاز! نسبة ادخارك ${(savingsRatio * 100).toStringAsFixed(0)}%',
          subtitle: 'استمر على هذا المعدل الرائع',
        ));
      }
    }

    // Spending trend
    final prevTotal = finance.totalPreviousMonthExpenses;
    final curTotal = finance.totalCurrentMonthExpenses;
    if (prevTotal > 0 && curTotal > prevTotal * 1.2) {
      final increase =
          ((curTotal - prevTotal) / prevTotal * 100).toStringAsFixed(0);
      alerts.add(_AlertItem(
        icon: Icons.trending_up_rounded,
        color: const Color(0xFFEF4444),
        title: 'ارتفاع في المصاريف بنسبة $increase%',
        subtitle: 'مقارنة بالشهر الماضي',
      ));
    } else if (prevTotal > 0 && curTotal < prevTotal * 0.8) {
      final decrease =
          ((prevTotal - curTotal) / prevTotal * 100).toStringAsFixed(0);
      alerts.add(_AlertItem(
        icon: Icons.trending_down_rounded,
        color: const Color(0xFF22C55E),
        title: 'انخفاض في المصاريف بنسبة $decrease%',
        subtitle: 'أحسنت! استمر في التوفير',
      ));
    }

    // Daily spending limit alert
    final settings = context.watch<SettingsProvider>();
    if (settings.dailySpendingLimit > 0) {
      final today = DateTime.now();
      final todayTotal = finance.currentMonthExpenses
          .where((e) =>
              e.date.year == today.year &&
              e.date.month == today.month &&
              e.date.day == today.day)
          .fold(0.0, (s, e) => s + e.amount);
      if (todayTotal > settings.dailySpendingLimit) {
        alerts.add(_AlertItem(
          icon: Icons.speed_rounded,
          color: const Color(0xFFEF4444),
          title: 'تجاوزت الحد اليومي!',
          subtitle:
              'صرفت ${Formatters.currency(todayTotal, symbol: sym)} من حد ${Formatters.currency(settings.dailySpendingLimit, symbol: sym)}',
        ));
      } else if (todayTotal > settings.dailySpendingLimit * 0.8) {
        alerts.add(_AlertItem(
          icon: Icons.speed_rounded,
          color: const Color(0xFFF59E0B),
          title: 'اقتربت من الحد اليومي',
          subtitle:
              'متبقي ${Formatters.currency(settings.dailySpendingLimit - todayTotal, symbol: sym)} فقط',
        ));
      }
    }

    // Mid-month alert
    if (finance.totalMonthlyIncome > 0 && DateTime.now().day >= 15) {
      final midMonthPct =
          finance.totalCurrentMonthExpenses / finance.totalMonthlyIncome;
      if (midMonthPct > 0.6 && midMonthPct < 1.0) {
        alerts.add(_AlertItem(
          icon: Icons.calendar_today_rounded,
          color: const Color(0xFFF59E0B),
          title: 'صرفت ${(midMonthPct * 100).toStringAsFixed(0)}% من دخلك',
          subtitle:
              'لسه نص الشهر وباقي ${(100 - midMonthPct * 100).toStringAsFixed(0)}% فقط',
        ));
      }
    }

    if (alerts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'تنبيهات ذكية', isDark: isDark),
        const SizedBox(height: 12),
        ...alerts.map((a) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: a.color.withValues(alpha: isDark ? 0.12 : 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: a.color.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: a.color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(a.icon, color: a.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.title,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(a.subtitle,
                            style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white38
                                    : AppColors.textHint)),
                      ],
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _AlertItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _AlertItem(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle});
}

// ─── Shared ───────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isDark;
  const _SectionTitle({required this.title, required this.isDark});
  @override
  Widget build(BuildContext context) => Text(
        title,
        style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : AppColors.textPrimary),
      );
}

// ─── Yesterday Comparison Card ────────────────────────────────────────────

class _YesterdayComparisonCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _YesterdayComparisonCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));

    final todayExpenses = finance.currentMonthExpenses
        .where((e) =>
            e.date.year == now.year &&
            e.date.month == now.month &&
            e.date.day == now.day)
        .fold(0.0, (s, e) => s + e.amount);

    final yesterdayExpenses = finance.expenses
        .where((e) =>
            e.date.year == yesterday.year &&
            e.date.month == yesterday.month &&
            e.date.day == yesterday.day)
        .fold(0.0, (s, e) => s + e.amount);

    final diff = todayExpenses - yesterdayExpenses;
    final isMore = diff > 0;
    final isSame = diff == 0 && todayExpenses == 0 && yesterdayExpenses == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isSame
                  ? Colors.grey.withValues(alpha: 0.12)
                  : isMore
                      ? AppColors.errorLight.withValues(alpha: 0.12)
                      : AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isSame
                  ? Icons.compare_arrows_rounded
                  : isMore
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
              color: isSame
                  ? Colors.grey
                  : isMore
                      ? AppColors.errorLight
                      : AppColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('مقارنة مع أمس',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white54 : AppColors.textHint)),
                const SizedBox(height: 2),
                Text(
                  isSame
                      ? 'نفس المستوى'
                      : isMore
                          ? 'صرفت ${Formatters.currencyCompact(diff.abs(), symbol: sym)} أكثر'
                          : 'وفرت ${Formatters.currencyCompact(diff.abs(), symbol: sym)}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('أمس',
                  style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white38 : AppColors.textHint)),
              Text(
                Formatters.currencyCompact(yesterdayExpenses, symbol: sym),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Weekly Comparison Card ─────────────────────────────────────────────────

class _WeeklyComparisonCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _WeeklyComparisonCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday % 7));
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));

    double thisWeek = 0;
    double lastWeek = 0;

    for (final e in finance.expenses) {
      if (!e.date.isBefore(weekStart)) {
        thisWeek += e.amount;
      } else if (!e.date.isBefore(lastWeekStart) &&
          e.date.isBefore(weekStart)) {
        lastWeek += e.amount;
      }
    }

    final diff = thisWeek - lastWeek;
    final pctChange = lastWeek > 0 ? ((diff / lastWeek) * 100) : 0.0;
    final isUp = diff > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isUp
                      ? [const Color(0xFFEF4444), const Color(0xFFEC4899)]
                      : [const Color(0xFF22C55E), const Color(0xFF10B981)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text('مقارنة أسبوعية',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.textPrimary)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isUp
                    ? AppColors.errorLight.withValues(alpha: 0.1)
                    : AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${isUp ? '+' : ''}${pctChange.toStringAsFixed(0)}%',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isUp ? AppColors.errorLight : AppColors.accent),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: _WeekColumn(
                  label: 'هذا الأسبوع',
                  amount: thisWeek,
                  sym: sym,
                  color: AppColors.primary,
                  isDark: isDark),
            ),
            Container(
                width: 1,
                height: 50,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.2)),
            Expanded(
              child: _WeekColumn(
                  label: 'الأسبوع الماضي',
                  amount: lastWeek,
                  sym: sym,
                  color: AppColors.textHint,
                  isDark: isDark),
            ),
          ]),
        ],
      ),
    );
  }
}

class _WeekColumn extends StatelessWidget {
  final String label;
  final double amount;
  final String sym;
  final Color color;
  final bool isDark;
  const _WeekColumn({
    required this.label,
    required this.amount,
    required this.sym,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(label,
          style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.white54 : AppColors.textHint)),
      const SizedBox(height: 4),
      Text(
        Formatters.currencyCompact(amount, symbol: sym),
        style:
            TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
      ),
    ]);
  }
}

// ─── Financial Insights Card ────────────────────────────────────────────────

class _FinancialInsightsCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _FinancialInsightsCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final insights = <_InsightItem>[];
    final income = finance.totalMonthlyIncome;
    final expenses = finance.totalCurrentMonthExpenses;
    final recurring = finance.totalRecurringMonthly;
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysPassed = now.day;
    final daysLeft = daysInMonth - daysPassed;

    // 1. Daily available budget
    if (income > 0 && daysLeft > 0) {
      final remaining = finance.remainingBalance;
      final dailyBudget = remaining / daysLeft;
      insights.add(_InsightItem(
        icon: Icons.account_balance_wallet_rounded,
        color:
            dailyBudget > 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
        title: 'ميزانيتك اليومية المتبقية',
        value: Formatters.currency(dailyBudget.abs(), symbol: sym),
        subtitle: 'لمدة $daysLeft يوم حتى نهاية الشهر',
      ));
    }

    // 2. Top spending category
    final topCategories = finance.topExpenseCategories;
    if (topCategories.isNotEmpty) {
      final top = topCategories.first;
      final pct = income > 0 ? (top.value / income * 100) : 0.0;
      insights.add(_InsightItem(
        icon: Icons.category_rounded,
        color: const Color(0xFF8B5CF6),
        title: 'أعلى فئة إنفاق: ${top.key}',
        value: Formatters.currency(top.value, symbol: sym),
        subtitle: '${pct.toStringAsFixed(0)}% من دخلك الشهري',
      ));
    }

    // 3. Recurring expense burden
    if (recurring > 0 && income > 0) {
      final pct = (recurring / income * 100);
      insights.add(_InsightItem(
        icon: Icons.repeat_rounded,
        color: pct > 50 ? const Color(0xFFEF4444) : const Color(0xFF3B82F6),
        title: 'المصروفات المتكررة',
        value: Formatters.currency(recurring, symbol: sym),
        subtitle: '${pct.toStringAsFixed(0)}% من دخلك شهرياً',
      ));
    }

    // 4. Spending velocity
    if (income > 0 && daysPassed > 0) {
      final expectedPct = daysPassed / daysInMonth;
      final actualPct = expenses / income;
      final velocity = actualPct / expectedPct;
      final isOver = velocity > 1.1;
      insights.add(_InsightItem(
        icon: isOver ? Icons.speed_rounded : Icons.check_circle_rounded,
        color: isOver ? const Color(0xFFF59E0B) : const Color(0xFF22C55E),
        title: isOver ? 'معدل الصرف أعلى من المتوقع' : 'معدل الصرف ممتاز',
        value: '${(velocity * 100).toStringAsFixed(0)}%',
        subtitle: isOver
            ? 'صرفت ${(actualPct * 100).toStringAsFixed(0)}% بينما مضى ${(expectedPct * 100).toStringAsFixed(0)}% من الشهر'
            : 'أنت تصرف بمعدل صحي ومتوازن',
      ));
    }

    // 5. Debt health
    final totalDebt = finance.totalIOwe;
    final totalOwed = finance.totalOwedToMe;
    if (totalDebt > 0 || totalOwed > 0) {
      final net = totalOwed - totalDebt;
      insights.add(_InsightItem(
        icon: Icons.handshake_rounded,
        color: net >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
        title: net >= 0 ? 'صافي الديون لصالحك' : 'صافي الديون عليك',
        value: Formatters.currency(net.abs(), symbol: sym),
        subtitle: net >= 0 ? 'لك أكثر مما عليك' : 'عليك أكثر مما لك',
      ));
    }

    if (insights.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(title: 'رؤى مالية', isDark: isDark),
        const SizedBox(height: 12),
        ...insights.map((item) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color:
                                  isDark ? Colors.white : AppColors.textPrimary,
                            )),
                        const SizedBox(height: 2),
                        Text(item.subtitle,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.white54
                                  : Colors.grey.shade500,
                            )),
                      ],
                    ),
                  ),
                  Text(
                    item.value,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: item.color,
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _InsightItem {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;
  const _InsightItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });
}
