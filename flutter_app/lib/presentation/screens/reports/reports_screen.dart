import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/download_helper.dart';
import '../../../data/models/expense.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(child: _ReportHeader(finance: finance, sym: sym)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabDelegate(
              tabBar: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textHint,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: const [
                  Tab(text: 'هذا الشهر'),
                  Tab(text: 'سنوي'),
                  Tab(text: 'التوزيع'),
                  Tab(text: 'مقارنة'),
                ],
              ),
              isDark: isDark,
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _MonthlyReport(finance: finance, sym: sym),
            _YearlyReport(finance: finance, sym: sym),
            _CategoryReport(finance: finance, sym: sym),
            _CompareReport(finance: finance, sym: sym),
          ],
        ),
      ),
    );
  }
}

// ── Tab Delegate ─────────────────────────────────────────────────────────────

class _TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final bool isDark;
  const _TabDelegate({required this.tabBar, required this.isDark});

  @override
  double get minExtent => tabBar.preferredSize.height + 1;
  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabDelegate old) => isDark != old.isDark;
}

// ── Report Header ─────────────────────────────────────────────────────────────

class _ReportHeader extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  const _ReportHeader({required this.finance, required this.sym});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (Navigator.canPop(context))
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.arrow_forward_ios_rounded,
                        color: Colors.white, size: 16),
                  ),
                ),
              const Icon(Icons.bar_chart_rounded,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              const Text(
                'التقارير والإحصائيات',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  final csv = finance.exportFullReportCsv();
                  final path = await downloadCsvFile(csv, 'flossk_report.csv');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تم تصدير التقرير: $path'),
                        backgroundColor: AppColors.successLight,
                      ),
                    );
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.download_rounded,
                          color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text('تصدير CSV',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(
                  label: 'الدخل الشهري',
                  value: Formatters.currency(finance.totalMonthlyIncome,
                      symbol: sym),
                  icon: Icons.trending_up_rounded,
                  color: AppColors.successLight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderStat(
                  label: 'المصروفات',
                  value: Formatters.currency(finance.totalCurrentMonthExpenses,
                      symbol: sym),
                  icon: Icons.trending_down_rounded,
                  color: AppColors.errorLight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderStat(
                  label: 'المتبقي',
                  value: Formatters.currency(finance.remainingBalance,
                      symbol: sym),
                  icon: Icons.account_balance_wallet_rounded,
                  color: finance.remainingBalance >= 0
                      ? AppColors.accent
                      : AppColors.errorLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _HeaderStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

// ─── Monthly Report ────────────────────────────────────────────────────────

class _MonthlyReport extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;

  const _MonthlyReport({required this.finance, required this.sym});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dailyData = finance.getDailyExpensesForCurrentMonth();
    final daysInMonth = DateUtils.getDaysInMonth(
      finance.selectedYear,
      finance.selectedMonth,
    );

    final barGroups = List.generate(daysInMonth, (i) {
      final day = i + 1;
      final amount = dailyData[day] ?? 0;
      return BarChartGroupData(
        x: day,
        barRods: [
          BarChartRodData(
            toY: amount,
            color: AppColors.error,
            width: 5,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      );
    });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // CSV Export button
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _exportCSV(context, finance, sym),
              icon: const Icon(Icons.download_rounded,
                  size: 18, color: AppColors.primary),
              label: const Text('تصدير CSV',
                  style: TextStyle(color: AppColors.primary)),
            ),
          ),
          // Summary Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.0,
            children: [
              _StatCard(
                label: 'إجمالي المصاريف',
                value: Formatters.currency(finance.totalCurrentMonthExpenses,
                    symbol: sym),
                color: AppColors.error,
                icon: Icons.arrow_upward_rounded,
                isDark: isDark,
              ),
              _StatCard(
                label: 'الرصيد المتبقي',
                value:
                    Formatters.currency(finance.remainingBalance, symbol: sym),
                color: finance.remainingBalance >= 0
                    ? AppColors.successLight
                    : AppColors.error,
                icon: Icons.account_balance_wallet_rounded,
                isDark: isDark,
              ),
              _StatCard(
                label: 'عدد العمليات',
                value: '${finance.currentMonthExpenses.length}',
                color: AppColors.info,
                icon: Icons.receipt_long_rounded,
                isDark: isDark,
              ),
              _StatCard(
                label: 'متوسط يومي',
                value: Formatters.currency(
                  finance.currentMonthExpenses.isEmpty
                      ? 0
                      : finance.totalCurrentMonthExpenses / daysInMonth,
                  symbol: sym,
                ),
                color: AppColors.primary,
                icon: Icons.today_rounded,
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('المصاريف اليومية', theme),
          const SizedBox(height: 12),
          if (dailyData.isEmpty)
            const _ChartEmpty()
          else
            _ChartCard(
              isDark: isDark,
              child: SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    barGroups: barGroups,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (v) => FlLine(
                        color: Colors.grey.withValues(alpha: 0.15),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (v, _) => Text(
                            v.toInt().toString(),
                            style: const TextStyle(
                                fontSize: 9, color: AppColors.textHint),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 5,
                          getTitlesWidget: (v, _) => Text(
                            v.toInt().toString(),
                            style: const TextStyle(
                                fontSize: 9, color: AppColors.textHint),
                          ),
                        ),
                      ),
                      topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false)),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          _sectionTitle('أعلى الفئات إنفاقاً', theme),
          const SizedBox(height: 12),
          ...finance.topExpenseCategories.map((entry) {
            final catData = Expense.predefinedCategories.firstWhere(
              (c) => c['name'] == entry.key,
              orElse: () =>
                  {'name': entry.key, 'icon': '📌', 'color': 0xFF78909C},
            );
            final pct = finance.totalCurrentMonthExpenses > 0
                ? entry.value / finance.totalCurrentMonthExpenses
                : 0.0;
            final color = Color(catData['color'] as int);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8)
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(catData['icon'] as String,
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Expanded(
                        child:
                            Text(entry.key, style: theme.textTheme.titleMedium),
                      ),
                      Text(
                        Formatters.currency(entry.value, symbol: sym),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Formatters.percentage(pct * 100),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 24),
          // ── Spending Forecast ──
          _SpendingForecast(finance: finance, sym: sym, isDark: isDark),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─── Spending Forecast Card ─────────────────────────────────────────────────

class _SpendingForecast extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _SpendingForecast(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final daysInMonth =
        DateUtils.getDaysInMonth(finance.selectedYear, finance.selectedMonth);
    final dayOfMonth = today.day;
    final curTotal = finance.totalCurrentMonthExpenses;

    if (curTotal == 0 || dayOfMonth < 2) return const SizedBox.shrink();

    final dailyAvg = curTotal / dayOfMonth;
    final forecast = dailyAvg * daysInMonth;
    final remaining = daysInMonth - dayOfMonth;
    final expectedRemaining = dailyAvg * remaining;
    final budgetTotal = finance.budgets.fold(0.0, (s, b) => s + b.amount);
    final willExceedBudget = budgetTotal > 0 && forecast > budgetTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('توقع المصاريف', Theme.of(context)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: willExceedBudget
                  ? [
                      const Color(0xFFEF4444).withValues(alpha: 0.08),
                      const Color(0xFFEF4444).withValues(alpha: 0.02)
                    ]
                  : [
                      AppColors.primary.withValues(alpha: 0.08),
                      AppColors.primary.withValues(alpha: 0.02)
                    ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: willExceedBudget
                  ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                  : AppColors.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (willExceedBudget
                              ? const Color(0xFFEF4444)
                              : AppColors.primary)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      willExceedBudget
                          ? Icons.warning_amber_rounded
                          : Icons.auto_graph_rounded,
                      color: willExceedBudget
                          ? const Color(0xFFEF4444)
                          : AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'توقع نهاية الشهر',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : AppColors.textPrimary),
                        ),
                        Text(
                          Formatters.currency(forecast, symbol: sym),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: willExceedBudget
                                ? const Color(0xFFEF4444)
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ForecastStat(
                    label: 'معدل يومي',
                    value: Formatters.currency(dailyAvg, symbol: sym),
                    isDark: isDark,
                  ),
                  _ForecastStat(
                    label: 'متوقع باقي الشهر',
                    value: Formatters.currency(expectedRemaining, symbol: sym),
                    isDark: isDark,
                  ),
                  if (budgetTotal > 0)
                    _ForecastStat(
                      label: 'الميزانية',
                      value: Formatters.currency(budgetTotal, symbol: sym),
                      isDark: isDark,
                    ),
                ],
              ),
              if (willExceedBudget) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.trending_up_rounded,
                          color: Color(0xFFEF4444), size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'بهذا المعدل ستتجاوز الميزانية بمبلغ ${Formatters.currency(forecast - budgetTotal, symbol: sym)}',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFEF4444),
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ForecastStat extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  const _ForecastStat(
      {required this.label, required this.value, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text(label,
              style: const TextStyle(fontSize: 9, color: AppColors.textHint)),
        ],
      ),
    );
  }
}

class _YearlyReport extends StatefulWidget {
  final FinanceProvider finance;
  final String sym;

  const _YearlyReport({required this.finance, required this.sym});

  @override
  State<_YearlyReport> createState() => _YearlyReportState();
}

class _YearlyReportState extends State<_YearlyReport> {
  List<Map<String, dynamic>> _monthlyData = [];
  final int _year = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await widget.finance.getMonthlyTotals(_year);
    setState(() => _monthlyData = data);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_monthlyData.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final annualTotal =
        _monthlyData.fold(0.0, (s, m) => s + (m['total'] as double));
    final maxVal = _monthlyData.fold(
            0.0,
            (mx, m) =>
                (m['total'] as double) > mx ? m['total'] as double : mx) *
        1.2;

    final barGroups = _monthlyData.map((m) {
      return BarChartGroupData(
        x: m['month'] as int,
        barRods: [
          BarChartRodData(
            toY: (m['total'] as double),
            gradient: const LinearGradient(
              colors: [AppColors.primaryLight, AppColors.primary],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            width: 16,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      );
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.calendar_today_rounded,
                      color: AppColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('مصاريف $_year',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                    Text(
                      Formatters.currency(annualTotal, symbol: widget.sym),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle('المصاريف الشهرية', theme),
          const SizedBox(height: 12),
          _ChartCard(
            isDark: isDark,
            child: SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  maxY: maxVal <= 0 ? 100 : maxVal,
                  barGroups: barGroups,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: Colors.grey.withValues(alpha: 0.15),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          const months = [
                            'ي',
                            'ف',
                            'م',
                            'أ',
                            'م',
                            'ي',
                            'ي',
                            'أ',
                            'س',
                            'أ',
                            'ن',
                            'د'
                          ];
                          final idx = v.toInt() - 1;
                          if (idx < 0 || idx >= 12) {
                            return const SizedBox();
                          }
                          return Text(months[idx],
                              style: const TextStyle(
                                  fontSize: 10, color: AppColors.textHint));
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 50,
                        getTitlesWidget: (v, _) => Text(
                          Formatters.currencyCompact(v, symbol: ''),
                          style: const TextStyle(
                              fontSize: 9, color: AppColors.textHint),
                        ),
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle('تفصيل شهري', theme),
          const SizedBox(height: 12),
          ...List.generate(_monthlyData.length, (i) {
            final m = _monthlyData[i];
            final total = m['total'] as double;
            final pct = annualTotal > 0 ? total / annualTotal : 0.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6)
                ],
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      Formatters.monthName(i + 1).substring(0, 3),
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    Formatters.currency(total, symbol: widget.sym),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// ─── Category Report ───────────────────────────────────────────────────────

class _CategoryReport extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;

  const _CategoryReport({required this.finance, required this.sym});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final byCategory = finance.expensesByCategory;

    if (byCategory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.heroGradient),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.pie_chart_outline_rounded,
                  size: 40, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'لا توجد بيانات بعد',
              style: TextStyle(
                  color: AppColors.textHint,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    final total = byCategory.values.fold(0.0, (s, v) => s + v);
    final sortedEntries = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final colors = [
      AppColors.catFood,
      AppColors.catTransport,
      AppColors.catHealth,
      AppColors.catShopping,
      AppColors.catEntertainment,
      AppColors.catHousing,
      AppColors.catEducation,
      AppColors.catOther,
    ];

    final sections = <PieChartSectionData>[];
    for (var i = 0; i < sortedEntries.length; i++) {
      final entry = sortedEntries[i];
      final pct = total > 0 ? entry.value / total * 100 : 0;
      sections.add(
        PieChartSectionData(
          value: entry.value,
          color: colors[i % colors.length],
          title: '${pct.toStringAsFixed(0)}%',
          radius: 80,
          titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _ChartCard(
            isDark: isDark,
            child: SizedBox(
              height: 240,
              child: PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 55,
                  sectionsSpace: 3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionTitle('توزيع المصاريف', theme),
          const SizedBox(height: 12),
          ...List.generate(sortedEntries.length, (i) {
            final entry = sortedEntries[i];
            final pct = total > 0 ? entry.value / total * 100 : 0;
            final color = colors[i % colors.length];
            final catData = Expense.predefinedCategories.firstWhere(
              (c) => c['name'] == entry.key,
              orElse: () =>
                  {'name': entry.key, 'icon': '📌', 'color': 0xFF78909C},
            );

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8)
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(catData['icon'] as String,
                      style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(entry.key, style: theme.textTheme.titleMedium),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(entry.value, symbol: sym),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        Formatters.percentage(pct.toDouble()),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textHint),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),
          _sectionTitle('توزيع الاستقطاعات', theme),
          const SizedBox(height: 12),
          if (finance.activeDeductions.isEmpty)
            const _ChartEmpty()
          else
            ...finance.activeDeductions.map((d) {
              final amount = d.computeAmount(finance.totalMonthlyIncome);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.warningLight.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.warningLight.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(d.name, style: theme.textTheme.titleMedium),
                    Text(
                      Formatters.currency(amount, symbol: sym),
                      style: const TextStyle(
                        color: AppColors.warningLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

void _exportCSV(BuildContext context, FinanceProvider finance, String sym) {
  final expenses = finance.currentMonthExpenses;
  if (expenses.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('لا توجد مصاريف لتصديرها')),
    );
    return;
  }
  final buffer = StringBuffer();
  buffer.writeln('التاريخ,الوصف,الفئة,المبلغ ($sym)');
  for (final e in expenses) {
    final date = Formatters.date(e.date);
    final title = e.title.replaceAll(',', ' ');
    final cat = e.category.replaceAll(',', ' ');
    buffer.writeln('$date,$title,$cat,${e.amount.toStringAsFixed(2)}');
  }
  final monthName = Formatters.monthName(finance.selectedMonth);
  final filename = 'فلوسك-$monthName-${finance.selectedYear}.csv';
  downloadCsvFile(buffer.toString(), filename);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('تم تصدير $filename')),
  );
}

// ─── Compare Report ────────────────────────────────────────────────────────

class _CompareReport extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;

  const _CompareReport({required this.finance, required this.sym});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final curTotal = finance.totalCurrentMonthExpenses;
    final prevTotal = finance.totalPreviousMonthExpenses;
    final diff = curTotal - prevTotal;
    final pct = prevTotal > 0 ? ((diff / prevTotal) * 100).abs() : 0.0;
    final isMore = diff > 0;
    final curName = Formatters.monthName(finance.selectedMonth);
    final prevName = Formatters.monthName(finance.previousMonth);

    final curCats = finance.expensesByCategory;
    final prevCats = finance.previousMonthByCategory;
    final allCats = {...curCats.keys, ...prevCats.keys}.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // Summary banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isMore
                    ? [
                        AppColors.error.withValues(alpha: 0.12),
                        AppColors.error.withValues(alpha: 0.04)
                      ]
                    : [
                        AppColors.successLight.withValues(alpha: 0.12),
                        AppColors.successLight.withValues(alpha: 0.04)
                      ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isMore
                    ? AppColors.error.withValues(alpha: 0.3)
                    : AppColors.successLight.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isMore
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  color: isMore ? AppColors.error : AppColors.successLight,
                  size: 36,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isMore
                            ? 'أنفقت أكثر من الشهر الماضي'
                            : 'أنفقت أقل من الشهر الماضي',
                        style: TextStyle(
                          color:
                              isMore ? AppColors.error : AppColors.successLight,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${pct.toStringAsFixed(1)}% ${isMore ? 'زيادة' : 'انخفاض'}    ${Formatters.currency(diff.abs(), symbol: sym)}',
                        style: const TextStyle(
                            color: AppColors.textHint, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Side-by-side totals
          Row(
            children: [
              Expanded(
                child: _CompareTile(
                  label: prevName,
                  value: Formatters.currency(prevTotal, symbol: sym),
                  color: AppColors.textHint,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CompareTile(
                  label: curName,
                  value: Formatters.currency(curTotal, symbol: sym),
                  color: AppColors.primary,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionTitle('مقارنة الفئات', theme),
          const SizedBox(height: 12),
          if (allCats.isEmpty)
            const _ChartEmpty()
          else
            ...allCats.map((cat) {
              final cur = curCats[cat] ?? 0;
              final prev = prevCats[cat] ?? 0;
              final maxVal = [cur, prev].reduce((a, b) => a > b ? a : b);
              final catData = Expense.predefinedCategories.firstWhere(
                (c) => c['name'] == cat,
                orElse: () => {'name': cat, 'icon': '📌', 'color': 0xFF78909C},
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(catData['icon'] as String,
                            style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(cat,
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // prev bar
                    _CompareBar(
                      label: prevName,
                      value: prev,
                      max: maxVal,
                      color: AppColors.textHint,
                      sym: sym,
                    ),
                    const SizedBox(height: 6),
                    // cur bar
                    _CompareBar(
                      label: curName,
                      value: cur,
                      max: maxVal,
                      color: AppColors.primary,
                      sym: sym,
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

class _CompareTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  const _CompareTile(
      {required this.label,
      required this.value,
      required this.color,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w800, fontSize: 16)),
        ],
      ),
    );
  }
}

class _CompareBar extends StatelessWidget {
  final String label;
  final double value;
  final double max;
  final Color color;
  final String sym;
  const _CompareBar({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    required this.sym,
  });

  @override
  Widget build(BuildContext context) {
    final frac = max > 0 ? (value / max).clamp(0.0, 1.0) : 0.0;
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(label,
              style: TextStyle(
                  fontSize: 10, color: color, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: frac,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          Formatters.currency(value, symbol: sym),
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool isDark;
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textHint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final Widget child;
  final bool isDark;
  const _ChartCard({required this.child, required this.isDark});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 2))
        ],
      ),
      child: child,
    );
  }
}

Widget _sectionTitle(String title, ThemeData theme) {
  return Text(
    title,
    style: theme.textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w800,
      fontSize: 16,
    ),
  );
}

class _ChartEmpty extends StatelessWidget {
  const _ChartEmpty();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Center(
        child: Text(
          'لا توجد بيانات كافية',
          style: TextStyle(color: AppColors.textHint),
        ),
      ),
    );
  }
}
