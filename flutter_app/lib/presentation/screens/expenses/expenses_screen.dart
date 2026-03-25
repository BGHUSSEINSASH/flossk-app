import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense.dart';
import 'add_expense_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _selectedCategory = 'الكل';
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _showSearch = false;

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

    final categories = [
      'الكل',
      ...Expense.predefinedCategories.map((c) => c['name'] as String)
    ];

    var filtered = _selectedCategory == 'الكل'
        ? finance.currentMonthExpenses
        : finance.currentMonthExpenses
            .where((e) => e.category == _selectedCategory)
            .toList();

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((e) =>
              e.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              e.category.contains(_searchQuery))
          .toList();
    }

    // Sort by date descending
    filtered.sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          _ExpensesHeader(
            finance: finance,
            sym: sym,
            isDark: isDark,
            showSearch: _showSearch,
            searchCtrl: _searchCtrl,
            searchQuery: _searchQuery,
            onToggleSearch: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) {
                _searchCtrl.clear();
                _searchQuery = '';
              }
            }),
            onSearchChanged: (v) => setState(() => _searchQuery = v),
          ),

          // ── Category chips ────────────────────────────────────────────
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              itemCount: categories.length,
              itemBuilder: (_, i) {
                final cat = categories[i];
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(left: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.errorLight
                          : (isDark ? AppColors.cardDark : Colors.white),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                  color: AppColors.errorLight
                                      .withValues(alpha: 0.25),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2))
                            ]
                          : [],
                    ),
                    child: Text(cat,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? Colors.white60
                                  : AppColors.textSecondary),
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 13,
                        )),
                  ),
                );
              },
            ),
          ),

          // ── Summary stat ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${filtered.length} عملية مسجلة',
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textHint,
                          fontWeight: FontWeight.w500)),
                  Text(
                      Formatters.currency(
                          filtered.fold(0.0, (s, e) => s + e.amount),
                          symbol: sym),
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.errorLight,
                          fontWeight: FontWeight.w800)),
                ]),
          ),

          // ── List ─────────────────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? _EmptyFiltered(isDark: isDark)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      return _ExpenseCard(
                        expense: filtered[i],
                        symbol: sym,
                        isDark: isDark,
                        onEdit: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    AddExpenseScreen(existing: filtered[i]))),
                        onDelete: () =>
                            _confirmDelete(context, finance, filtered[i].id!),
                        onRepeat: () => _repeatExpense(finance, filtered[i]),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expenses_fab',
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('+  مصروف جديد'),
        backgroundColor: AppColors.errorLight,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
    );
  }

  void _repeatExpense(FinanceProvider finance, Expense expense) {
    final repeated = Expense(
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      date: DateTime.now(),
      note: expense.note,
    );
    finance.addExpense(repeated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم تكرار المصروف بتاريخ اليوم ✅'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _confirmDelete(BuildContext context, FinanceProvider finance, int id) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('حذف المصروف؟',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: const Text('لن يمكن التراجع عن هذا الإجراء.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                finance.deleteExpense(id);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.errorLight,
                  foregroundColor: Colors.white),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Header ───────────────────────────────────────────────────────────────────

class _ExpensesHeader extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  final bool showSearch;
  final TextEditingController searchCtrl;
  final String searchQuery;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;

  const _ExpensesHeader({
    required this.finance,
    required this.sym,
    required this.isDark,
    required this.showSearch,
    required this.searchCtrl,
    required this.searchQuery,
    required this.onToggleSearch,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, MediaQuery.of(context).padding.top + 12, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: AppColors.expenseGradient,
            begin: Alignment.topRight,
            end: Alignment.bottomLeft),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مصروفات ${Formatters.monthName(finance.selectedMonth)}',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const Text('المصروفات',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
          ]),
          Row(children: [
            // Month navigation
            _NavBtn(
                icon: Icons.chevron_right_rounded,
                onTap: () {
                  if (finance.selectedMonth > 1) {
                    finance.setSelectedMonth(
                        finance.selectedMonth - 1, finance.selectedYear);
                  } else {
                    finance.setSelectedMonth(12, finance.selectedYear - 1);
                  }
                }),
            const SizedBox(width: 4),
            _NavBtn(
                icon: Icons.chevron_left_rounded,
                onTap: () {
                  final now = DateTime.now();
                  final isCurrentMonth = finance.selectedMonth == now.month &&
                      finance.selectedYear == now.year;
                  if (!isCurrentMonth) {
                    if (finance.selectedMonth < 12) {
                      finance.setSelectedMonth(
                          finance.selectedMonth + 1, finance.selectedYear);
                    } else {
                      finance.setSelectedMonth(1, finance.selectedYear + 1);
                    }
                  }
                }),
            const SizedBox(width: 4),
            _NavBtn(icon: Icons.search_rounded, onTap: onToggleSearch),
          ]),
        ]),
        if (showSearch) ...[
          const SizedBox(height: 12),
          TextField(
            controller: searchCtrl,
            onChanged: onSearchChanged,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'ابحث عن مصروف...',
              hintStyle: const TextStyle(color: Colors.white60),
              prefixIcon:
                  const Icon(Icons.search_rounded, color: Colors.white60),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.15),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Row(children: [
            _StatPill(
                label: 'الإجمالي',
                value: Formatters.currencyCompact(
                    finance.totalCurrentMonthExpenses,
                    symbol: sym)),
            const SizedBox(width: 10),
            _StatPill(
                label: 'من الراتب',
                value: '${finance.expensePercentage.toStringAsFixed(0)}%'),
            const SizedBox(width: 10),
            _StatPill(
                label: 'عدد العمليات',
                value: '${finance.currentMonthExpenses.length}'),
          ]),
        ],
      ]),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}

class _StatPill extends StatelessWidget {
  final String label, value;
  const _StatPill({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10)),
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12)),
          Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 10)),
        ]),
      );
}

// ─── Expense Card ─────────────────────────────────────────────────────────────

class _ExpenseCard extends StatelessWidget {
  final Expense expense;
  final String symbol;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRepeat;
  const _ExpenseCard(
      {required this.expense,
      required this.symbol,
      required this.isDark,
      required this.onEdit,
      required this.onDelete,
      required this.onRepeat});

  @override
  Widget build(BuildContext context) {
    final cat = Expense.predefinedCategories.firstWhere(
      (c) => c['name'] == expense.category,
      orElse: () =>
          {'name': expense.category, 'icon': '📌', 'color': 0xFF78716C},
    );
    final color = Color(cat['color'] as int);

    return Dismissible(
      key: Key('exp_${expense.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async => false,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
            color: AppColors.errorLight.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(18)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.errorLight),
      ),
      child: GestureDetector(
        onLongPress: () => _showOptions(context),
        child: Container(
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
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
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
            subtitle:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${expense.category} • ${Formatters.relativeDate(expense.date)}',
                  style: TextStyle(
                      fontSize: 11,
                      color:
                          isDark ? Colors.white38 : AppColors.textSecondary)),
              if (expense.note != null && expense.note!.isNotEmpty)
                Text(expense.note!,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                        fontStyle: FontStyle.italic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
            ]),
            trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Formatters.currency(expense.amount, symbol: symbol),
                      style: const TextStyle(
                          color: AppColors.errorLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(
                        onTap: onRepeat,
                        child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6)),
                            child: const Icon(Icons.replay_rounded,
                                size: 14, color: AppColors.accent))),
                    const SizedBox(width: 6),
                    GestureDetector(
                        onTap: onEdit,
                        child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6)),
                            child: const Icon(Icons.edit_outlined,
                                size: 14, color: AppColors.primary))),
                    const SizedBox(width: 6),
                    GestureDetector(
                        onTap: onDelete,
                        child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                                color:
                                    AppColors.errorLight.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6)),
                            child: const Icon(Icons.delete_outline_rounded,
                                size: 14, color: AppColors.errorLight))),
                  ]),
                ]),
          ),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.surfaceDark
                  : Colors.white,
              borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 8),
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 8),
            ListTile(
                leading:
                    const Icon(Icons.edit_rounded, color: AppColors.primary),
                title: const Text('تعديل'),
                onTap: () {
                  Navigator.pop(context);
                  onEdit();
                }),
            const Divider(height: 1),
            ListTile(
                leading:
                    const Icon(Icons.replay_rounded, color: AppColors.accent),
                title: const Text('تكرار بتاريخ اليوم'),
                onTap: () {
                  Navigator.pop(context);
                  onRepeat();
                }),
            const Divider(height: 1),
            ListTile(
                leading: const Icon(Icons.delete_rounded,
                    color: AppColors.errorLight),
                title: const Text('حذف',
                    style: TextStyle(color: AppColors.errorLight)),
                onTap: () {
                  Navigator.pop(context);
                  onDelete();
                }),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }
}

// ─── Empty ────────────────────────────────────────────────────────────────────

class _EmptyFiltered extends StatelessWidget {
  final bool isDark;
  const _EmptyFiltered({required this.isDark});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                  color: AppColors.errorLight.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.receipt_long_outlined,
                  size: 40, color: AppColors.errorLight)),
          const SizedBox(height: 16),
          Text('لا توجد نتائج',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('جرب تغيير الفئة أو كلمة البحث',
              style: TextStyle(color: AppColors.textHint, fontSize: 13)),
        ]),
      );
}
