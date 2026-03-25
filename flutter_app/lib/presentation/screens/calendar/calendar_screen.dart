import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
      _selectedDay = null;
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
      _selectedDay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sym = settings.currencySymbol;
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF);
    final surface = isDark ? AppColors.surfaceDark : Colors.white;

    // Build a map of day → list of expenses for the focused month
    final Map<int, List<dynamic>> expensesByDay = {};
    for (final e in finance.expenses) {
      if (e.date.year == _focusedMonth.year &&
          e.date.month == _focusedMonth.month) {
        expensesByDay.putIfAbsent(e.date.day, () => []).add(e);
      }
    }

    // Monthly totals
    final monthExpenses = finance.expenses.where((e) =>
        e.date.year == _focusedMonth.year &&
        e.date.month == _focusedMonth.month);
    final totalOut = monthExpenses.fold<double>(0, (s, e) => s + e.amount);
    final totalIn =
        finance.activeIncomeSources.fold<double>(0, (s, inc) => s + inc.amount);

    final selectedExpenses =
        _selectedDay != null ? (expensesByDay[_selectedDay!.day] ?? []) : [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: CustomScrollView(
          slivers: [
            // ── Header ──
            SliverAppBar(
              expandedHeight: 140,
              pinned: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('التقويم المالي',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 2),
                          Text(
                            '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _SummaryChip(
                            icon: Icons.arrow_upward_rounded,
                            color: const Color(0xFF22C55E),
                            label: Formatters.currency(totalIn, symbol: sym),
                          ),
                          const SizedBox(width: 8),
                          _SummaryChip(
                            icon: Icons.arrow_downward_rounded,
                            color: const Color(0xFFEF4444),
                            label: Formatters.currency(totalOut, symbol: sym),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // ── Month switcher ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: _prevMonth,
                          icon: const Icon(Icons.chevron_right_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                isDark ? AppColors.surfaceDark : Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        Text(
                          '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color:
                                isDark ? Colors.white : const Color(0xFF1E1B4B),
                          ),
                        ),
                        IconButton(
                          onPressed: _nextMonth,
                          icon: const Icon(Icons.chevron_left_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                isDark ? AppColors.surfaceDark : Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Calendar Grid ──
                    Container(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Day-of-week labels
                          Row(
                            children: [
                              'أحد',
                              'إثن',
                              'ثلث',
                              'أرب',
                              'خمس',
                              'جمع',
                              'سبت'
                            ]
                                .map((d) => Expanded(
                                      child: Center(
                                        child: Text(d,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? Colors.white54
                                                  : Colors.grey.shade500,
                                            )),
                                      ),
                                    ))
                                .toList(),
                          ),
                          const SizedBox(height: 8),
                          _buildCalendarGrid(
                              context, expensesByDay, isDark, sym),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Selected day transactions ──
                    if (_selectedDay != null) ...[
                      Row(
                        children: [
                          Text(
                            'مصروفات ${_selectedDay!.day} ${_monthName(_focusedMonth.month)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1E1B4B),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${selectedExpenses.length} عملية',
                            style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? Colors.white54
                                    : Colors.grey.shade500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (selectedExpenses.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.event_available_outlined,
                                  size: 40,
                                  color: isDark
                                      ? Colors.white24
                                      : Colors.grey.shade300),
                              const SizedBox(height: 8),
                              Text('لا توجد مصروفات في هذا اليوم',
                                  style: TextStyle(
                                      color: isDark
                                          ? Colors.white38
                                          : Colors.grey.shade400)),
                            ],
                          ),
                        )
                      else
                        ...selectedExpenses.map((e) => _ExpenseTile(
                              expense: e,
                              sym: sym,
                              isDark: isDark,
                              surface: surface,
                            )),
                    ] else ...[
                      // No day selected: show month summary
                      _MonthSummaryCard(
                        expensesByDay: expensesByDay,
                        focusedMonth: _focusedMonth,
                        sym: sym,
                        isDark: isDark,
                        surface: surface,
                      ),
                    ],
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    Map<int, List<dynamic>> expensesByDay,
    bool isDark,
    String sym,
  ) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    // weekday: Mon=1..Sun=7, we want Sun=0..Sat=6
    int startOffset = firstDay.weekday % 7;
    final today = DateTime.now();

    // Calculate daily average for color coding
    final allAmounts = <double>[];
    for (final entry in expensesByDay.entries) {
      final dayTotal =
          entry.value.fold<double>(0, (s, e) => s + (e.amount as double));
      allAmounts.add(dayTotal);
    }
    final avgAmount = allAmounts.isEmpty
        ? 0.0
        : allAmounts.fold(0.0, (s, v) => s + v) / allAmounts.length;

    final cells = <Widget>[];
    for (int i = 0; i < startOffset; i++) {
      cells.add(const SizedBox());
    }
    for (int day = 1; day <= daysInMonth; day++) {
      final isToday = today.year == _focusedMonth.year &&
          today.month == _focusedMonth.month &&
          today.day == day;
      final isSelected = _selectedDay?.day == day;
      final hasExpenses = expensesByDay.containsKey(day);
      final dayTotal = hasExpenses
          ? expensesByDay[day]!
              .fold<double>(0, (s, e) => s + (e.amount as double))
          : 0.0;
      cells.add(_DayCell(
        day: day,
        isToday: isToday,
        isSelected: isSelected,
        hasExpenses: hasExpenses,
        dayTotal: dayTotal,
        avgAmount: avgAmount,
        isDark: isDark,
        onTap: () {
          setState(() {
            _selectedDay = _selectedDay?.day == day
                ? null
                : DateTime(_focusedMonth.year, _focusedMonth.month, day);
          });
        },
      ));
    }

    final rows = <Widget>[];
    for (int i = 0; i < cells.length; i += 7) {
      final end = (i + 7 < cells.length) ? i + 7 : cells.length;
      final rowCells = cells.sublist(i, end);
      while (rowCells.length < 7) {
        rowCells.add(const SizedBox());
      }
      rows.add(Row(
        children: rowCells.map((c) => Expanded(child: c)).toList(),
      ));
      if (i + 7 < cells.length) rows.add(const SizedBox(height: 4));
    }
    return Column(children: rows);
  }

  String _monthName(int month) {
    const names = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];
    return names[month];
  }
}

// ─── Day Cell ─────────────────────────────────────────────────────────────

class _DayCell extends StatelessWidget {
  final int day;
  final bool isToday;
  final bool isSelected;
  final bool hasExpenses;
  final double dayTotal;
  final double avgAmount;
  final bool isDark;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.hasExpenses,
    required this.dayTotal,
    required this.avgAmount,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.transparent;
    Color textColor = isDark ? Colors.white70 : const Color(0xFF374151);

    if (isSelected) {
      bg = AppColors.primary;
      textColor = Colors.white;
    } else if (isToday) {
      bg = AppColors.primary.withValues(alpha: 0.15);
      textColor = AppColors.primary;
    } else if (hasExpenses) {
      // Color-code based on spending level
      if (dayTotal > avgAmount * 1.5) {
        bg = const Color(0xFFEF4444)
            .withValues(alpha: 0.12); // high spending - red
      } else if (dayTotal > avgAmount * 0.5) {
        bg = const Color(0xFFF59E0B).withValues(alpha: 0.10); // medium - amber
      } else {
        bg = const Color(0xFF22C55E).withValues(alpha: 0.10); // low - green
      }
    }

    // Dot color based on spending level
    Color dotColor;
    if (dayTotal > avgAmount * 1.5) {
      dotColor = const Color(0xFFEF4444);
    } else if (dayTotal > avgAmount * 0.5) {
      dotColor = const Color(0xFFF59E0B);
    } else {
      dotColor = const Color(0xFF22C55E);
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(2),
        height: 40,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    isSelected || isToday ? FontWeight.w700 : FontWeight.w400,
                color: textColor,
              ),
            ),
            if (hasExpenses && !isSelected)
              Positioned(
                bottom: 5,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isToday ? AppColors.primary : dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Expense Tile ──────────────────────────────────────────────────────────

class _ExpenseTile extends StatelessWidget {
  final dynamic expense;
  final String sym;
  final bool isDark;
  final Color surface;

  const _ExpenseTile({
    required this.expense,
    required this.sym,
    required this.isDark,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.arrow_downward_rounded,
                color: Color(0xFFEF4444), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                    )),
                if (expense.category.isNotEmpty)
                  Text(expense.category,
                      style: TextStyle(
                          fontSize: 12,
                          color:
                              isDark ? Colors.white38 : Colors.grey.shade500)),
              ],
            ),
          ),
          Text(
            Formatters.currency(expense.amount as double, symbol: sym),
            style: const TextStyle(
              color: Color(0xFFEF4444),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Month Summary Card ────────────────────────────────────────────────────

class _MonthSummaryCard extends StatelessWidget {
  final Map<int, List<dynamic>> expensesByDay;
  final DateTime focusedMonth;
  final String sym;
  final bool isDark;
  final Color surface;

  const _MonthSummaryCard({
    required this.expensesByDay,
    required this.focusedMonth,
    required this.sym,
    required this.isDark,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    if (expensesByDay.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(Icons.calendar_today_outlined,
                size: 48,
                color: isDark ? Colors.white24 : Colors.grey.shade200),
            const SizedBox(height: 12),
            Text('لا توجد مصروفات هذا الشهر',
                style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.grey.shade400)),
          ],
        ),
      );
    }

    // Top 3 busiest days
    final sorted = expensesByDay.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final top = sorted.take(3).toList();

    // No-spend days
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final today = DateTime.now();
    final lastDay =
        (focusedMonth.year == today.year && focusedMonth.month == today.month)
            ? today.day
            : daysInMonth;
    final noSpendDays = lastDay - expensesByDay.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Color legend
          Row(
            children: [
              const _LegendDot(color: Color(0xFF22C55E), label: 'منخفض'),
              const SizedBox(width: 12),
              const _LegendDot(color: Color(0xFFF59E0B), label: 'متوسط'),
              const SizedBox(width: 12),
              const _LegendDot(color: Color(0xFFEF4444), label: 'مرتفع'),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$noSpendDays يوم بدون إنفاق',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF22C55E)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('أنشط الأيام إنفاقاً',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF1E1B4B),
              )),
          const SizedBox(height: 12),
          ...top.map((entry) {
            final totalAmt =
                entry.value.fold<double>(0, (s, e) => s + (e.amount as double));
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text('${entry.key}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${entry.value.length} عملية',
                        style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF374151))),
                  ),
                  Text(Formatters.currency(totalAmt, symbol: sym),
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      )),
                ],
              ),
            );
          }),
          const SizedBox(height: 4),
          Text('اضغط على يوم لعرض تفاصيله',
              style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white30 : Colors.grey.shade400)),
        ],
      ),
    );
  }
}

// ─── Legend Dot ────────────────────────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white54
                    : Colors.grey.shade600)),
      ],
    );
  }
}

// ─── Summary Chip ──────────────────────────────────────────────────────────

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  const _SummaryChip(
      {required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
