import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/income_source.dart';
import '../../../data/models/deduction.dart';
import '../../../data/models/savings_goal.dart';
import '../../../data/models/wallet.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _filter =
      'all'; // all, expenses, income, deductions, goals, wallets, debts
  final _dateFormat = DateFormat('yyyy/MM/dd');

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final results = _buildResults(finance, sym);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
        body: SafeArea(
          child: Column(
            children: [
              // Search header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Search field
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(Icons.arrow_forward_rounded,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.textPrimary),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            autofocus: true,
                            onChanged: (v) => setState(() => _query = v),
                            decoration: InputDecoration(
                              hintText: 'ابحث في مصاريفك، دخلك، أهدافك...',
                              hintStyle:
                                  const TextStyle(color: AppColors.textHint),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              prefixIcon: const Icon(Icons.search_rounded,
                                  color: AppColors.primary),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                      icon: const Icon(Icons.close_rounded,
                                          color: AppColors.textHint, size: 20),
                                    )
                                  : null,
                              filled: true,
                              fillColor: isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : const Color(0xFFF0F4FF),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 0),
                            ),
                            style: TextStyle(
                              color:
                                  isDark ? Colors.white : AppColors.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Filter chips
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _filterChip('الكل', 'all', isDark),
                          _filterChip('المصاريف', 'expenses', isDark),
                          _filterChip('الدخل', 'income', isDark),
                          _filterChip('الخصومات', 'deductions', isDark),
                          _filterChip('الأهداف', 'goals', isDark),
                          _filterChip('المحافظ', 'wallets', isDark),
                          _filterChip('الديون', 'debts', isDark),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Results
              Expanded(
                child: _query.isEmpty
                    ? _buildEmptySearch(isDark)
                    : results.isEmpty
                        ? _buildNoResults(isDark)
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: results.length,
                            itemBuilder: (_, i) => results[i],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String label, String value, bool isDark) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary
                : isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFE8ECF4),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : isDark
                      ? Colors.white60
                      : AppColors.textSecondary,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearch(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_rounded,
              size: 64, color: isDark ? Colors.white24 : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('ابحث عن أي شيء',
              style: TextStyle(
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('مصاريف، دخل، أهداف، محافظ، ديون...',
              style: TextStyle(
                  color: isDark ? Colors.white24 : Colors.grey.shade400,
                  fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildNoResults(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded,
              size: 64, color: isDark ? Colors.white24 : Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('لا توجد نتائج لـ "$_query"',
              style: TextStyle(
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  List<Widget> _buildResults(FinanceProvider finance, String sym) {
    if (_query.isEmpty) return [];
    final q = _query.toLowerCase();
    final results = <Widget>[];

    // Expenses
    if (_filter == 'all' || _filter == 'expenses') {
      final matches = finance.expenses.where((e) =>
          e.title.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q) ||
          (e.note?.toLowerCase().contains(q) ?? false));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader('المصاريف', Icons.receipt_long_rounded,
            AppColors.error, matches.length));
        for (final e in matches.take(20)) {
          results.add(_expenseTile(e, sym));
        }
      }
    }

    // Income
    if (_filter == 'all' || _filter == 'income') {
      final matches =
          finance.incomeSources.where((s) => s.name.toLowerCase().contains(q));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader('مصادر الدخل', Icons.savings_rounded,
            AppColors.success, matches.length));
        for (final s in matches.take(20)) {
          results.add(_incomeTile(s, sym));
        }
      }
    }

    // Deductions
    if (_filter == 'all' || _filter == 'deductions') {
      final matches = finance.deductions.where((d) =>
          d.name.toLowerCase().contains(q) ||
          d.category.toLowerCase().contains(q));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader('الخصومات', Icons.account_balance_rounded,
            AppColors.warning, matches.length));
        for (final d in matches.take(20)) {
          results.add(_deductionTile(d, sym));
        }
      }
    }

    // Goals
    if (_filter == 'all' || _filter == 'goals') {
      final matches =
          finance.goals.where((g) => g.name.toLowerCase().contains(q));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader('الأهداف', Icons.flag_rounded,
            AppColors.accentPurple, matches.length));
        for (final g in matches.take(20)) {
          results.add(_goalTile(g, sym));
        }
      }
    }

    // Wallets
    if (_filter == 'all' || _filter == 'wallets') {
      final matches =
          finance.wallets.where((w) => w.name.toLowerCase().contains(q));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader(
            'المحافظ',
            Icons.account_balance_wallet_rounded,
            AppColors.primary,
            matches.length));
        for (final w in matches.take(20)) {
          results.add(_walletTile(w, sym));
        }
      }
    }

    // Debts
    if (_filter == 'all' || _filter == 'debts') {
      final matches = finance.debts.where((d) =>
          d.personName.toLowerCase().contains(q) ||
          (d.note?.toLowerCase().contains(q) ?? false));
      if (matches.isNotEmpty) {
        results.add(_sectionHeader('الديون', Icons.handshake_rounded,
            AppColors.accentOrange, matches.length));
        for (final d in matches.take(20)) {
          results.add(_debtTile(d, sym));
        }
      }
    }

    return results;
  }

  Widget _sectionHeader(String title, IconData icon, Color color, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Text(title,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count',
                style: TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }

  Widget _resultCard({
    required Widget leading,
    required String title,
    required String subtitle,
    required String trailing,
    required Color trailingColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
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
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : AppColors.textHint)),
              ],
            ),
          ),
          Text(trailing,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: trailingColor)),
        ],
      ),
    );
  }

  Widget _expenseTile(Expense e, String sym) {
    final cat = Expense.predefinedCategories.firstWhere(
      (c) => c['name'] == e.category,
      orElse: () => {'icon': '📌', 'color': 0xFF78909C},
    );
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Color(cat['color'] as int).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child:
              Text(cat['icon'] as String, style: const TextStyle(fontSize: 18)),
        ),
      ),
      title: e.title,
      subtitle: '${e.category} • ${_dateFormat.format(e.date)}',
      trailing: '-${_formatNum(e.amount)} $sym',
      trailingColor: AppColors.error,
    );
  }

  Widget _incomeTile(IncomeSource s, String sym) {
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.savings_rounded,
            color: AppColors.success, size: 20),
      ),
      title: s.name,
      subtitle:
          '${s.type == 'salary' ? 'راتب' : 'دخل إضافي'} • ${s.isActive ? 'نشط' : 'متوقف'}',
      trailing: '+${_formatNum(s.amount)} $sym',
      trailingColor: AppColors.success,
    );
  }

  Widget _deductionTile(Deduction d, String sym) {
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.account_balance_rounded,
            color: AppColors.warning, size: 20),
      ),
      title: d.name,
      subtitle:
          '${d.category} • ${d.amountType == 'percentage' ? '${d.amount}%' : '${_formatNum(d.amount)} $sym'}',
      trailing: d.amountType == 'percentage'
          ? '${d.amount}%'
          : '-${_formatNum(d.amount)} $sym',
      trailingColor: AppColors.warning,
    );
  }

  Widget _goalTile(SavingsGoal g, String sym) {
    final percent = (g.progressPercent * 100).toStringAsFixed(0);
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.accentPurple.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(g.icon, style: const TextStyle(fontSize: 18)),
        ),
      ),
      title: g.name,
      subtitle:
          '$percent% • ${_formatNum(g.savedAmount)}/${_formatNum(g.targetAmount)} $sym',
      trailing: g.isCompleted ? '✅' : '${_formatNum(g.remaining)} $sym',
      trailingColor: g.isCompleted ? AppColors.success : AppColors.accentPurple,
    );
  }

  Widget _walletTile(Wallet w, String sym) {
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(w.icon, style: const TextStyle(fontSize: 18)),
        ),
      ),
      title: w.name,
      subtitle: w.typeLabel,
      trailing: '${_formatNum(w.balance)} $sym',
      trailingColor: AppColors.primary,
    );
  }

  Widget _debtTile(Debt d, String sym) {
    return _resultCard(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.accentOrange.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          d.type == 'owed_to_me'
              ? Icons.arrow_downward_rounded
              : Icons.arrow_upward_rounded,
          color: AppColors.accentOrange,
          size: 20,
        ),
      ),
      title: d.personName,
      subtitle: '${d.typeLabel} • ${d.isSettled ? 'مسوّى' : 'نشط'}',
      trailing: '${_formatNum(d.remainingAmount)} $sym',
      trailingColor:
          d.type == 'owed_to_me' ? AppColors.success : AppColors.error,
    );
  }

  String _formatNum(double n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) {
      return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
    }
    return n.toStringAsFixed(n.truncateToDouble() == n ? 0 : 1);
  }
}
