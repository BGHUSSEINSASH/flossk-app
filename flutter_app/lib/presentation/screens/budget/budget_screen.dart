import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/budget.dart';
import '../../../data/models/expense.dart';
import '../../widgets/voice_text_field.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalBudget = finance.budgets.fold(0.0, (s, b) => s + b.amount);
    final totalSpent = finance.totalCurrentMonthExpenses;
    final remaining = totalBudget - totalSpent;
    final overallProgress =
        totalBudget > 0 ? (totalSpent / totalBudget).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──
          SliverToBoxAdapter(
            child: _BudgetHeader(
              totalBudget: totalBudget,
              totalSpent: totalSpent,
              remaining: remaining,
              progress: overallProgress,
              month: finance.selectedMonth,
              year: finance.selectedYear,
              sym: sym,
            ),
          ),

          // ── Category Budget Cards ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) {
                  final cat = Expense.predefinedCategories[i];
                  final name = cat['name'] as String;
                  final icon = cat['icon'] as String;
                  final color = Color(cat['color'] as int);
                  final budget = finance.getBudgetForCategory(name);
                  final spent = finance.getSpentForCategory(name);
                  final progress = finance.getBudgetUsagePercent(name);
                  final isOver = budget != null && spent > budget.amount;

                  return _BudgetCategoryCard(
                    name: name,
                    icon: icon,
                    color: color,
                    budget: budget,
                    spent: spent,
                    progress: progress,
                    isOver: isOver,
                    isDark: isDark,
                    sym: sym,
                    onEdit: () => _showBudgetSheet(
                        context, finance, settings, name, budget),
                  );
                },
                childCount: Expense.predefinedCategories.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBudgetSheet(
    BuildContext context,
    FinanceProvider finance,
    SettingsProvider settings,
    String category,
    Budget? existing,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BudgetSheet(
        category: category,
        existing: existing,
        finance: finance,
        settings: settings,
      ),
    );
  }
}

// ── Hero Header ─────────────────────────────────────────────────────────────

class _BudgetHeader extends StatelessWidget {
  final double totalBudget;
  final double totalSpent;
  final double remaining;
  final double progress;
  final int month;
  final int year;
  final String sym;

  const _BudgetHeader({
    required this.totalBudget,
    required this.totalSpent,
    required this.remaining,
    required this.progress,
    required this.month,
    required this.year,
    required this.sym,
  });

  @override
  Widget build(BuildContext context) {
    final isOver = remaining < 0;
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
              const Icon(Icons.account_balance_wallet_rounded,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              const Text(
                'الميزانية الشهرية',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  Formatters.monthName(month),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'المنصرف',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    Text(
                      Formatters.currency(totalSpent, symbol: sym),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'من ${Formatters.currency(totalBudget, symbol: sym)}',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isOver
                          ? AppColors.error.withValues(alpha: 0.25)
                          : AppColors.successLight.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isOver
                          ? 'تجاوزت بـ ${Formatters.currency(remaining.abs(), symbol: sym)}'
                          : 'متبقي ${Formatters.currency(remaining, symbol: sym)}',
                      style: TextStyle(
                        color: isOver
                            ? AppColors.errorLight
                            : AppColors.successLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Overall progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver
                    ? AppColors.errorLight
                    : progress > 0.85
                        ? AppColors.warningLight
                        : AppColors.successLight,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(progress * 100).toStringAsFixed(0)}% من الميزانية الإجمالية',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ── Budget Category Card ─────────────────────────────────────────────────────

class _BudgetCategoryCard extends StatelessWidget {
  final String name;
  final String icon;
  final Color color;
  final Budget? budget;
  final double spent;
  final double progress;
  final bool isOver;
  final bool isDark;
  final String sym;
  final VoidCallback onEdit;

  const _BudgetCategoryCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.budget,
    required this.spent,
    required this.progress,
    required this.isOver,
    required this.isDark,
    required this.sym,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final progressColor = isOver
        ? AppColors.error
        : progress > 0.85
            ? AppColors.warningLight
            : color;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(icon, style: const TextStyle(fontSize: 22)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        budget == null
                            ? 'لم تحدد ميزانية'
                            : 'الميزانية: ${Formatters.currency(budget!.amount, symbol: sym)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.currency(spent, symbol: sym),
                      style: TextStyle(
                        color: spent > 0 ? progressColor : AppColors.textHint,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: onEdit,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          budget == null ? 'تحديد' : 'تعديل',
                          style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (budget != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: progressColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (isOver)
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 12, color: AppColors.error),
                        const SizedBox(width: 3),
                        Text(
                          'تجاوز بـ ${Formatters.currency(spent - budget!.amount, symbol: sym)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      'متبقي ${Formatters.currency(budget!.amount - spent, symbol: sym)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Budget Sheet ─────────────────────────────────────────────────────────────

class _BudgetSheet extends StatefulWidget {
  final String category;
  final Budget? existing;
  final FinanceProvider finance;
  final SettingsProvider settings;

  const _BudgetSheet({
    required this.category,
    required this.existing,
    required this.finance,
    required this.settings,
  });

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.amount.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          left: 20,
          right: 20,
          top: 8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'ميزانية ${widget.category}',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 20),
            VoiceTextField(
              controller: _ctrl,
              label: 'الميزانية الشهرية',
              prefixIcon: Icons.attach_money,
              isNumberField: true,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.existing != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        widget.finance.deleteBudget(widget.existing!.id!);
                        Navigator.pop(context);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('حذف'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      final amount = double.tryParse(_ctrl.text);
                      if (amount != null && amount > 0) {
                        widget.finance.addOrUpdateBudget(
                          Budget(
                            id: widget.existing?.id,
                            category: widget.category,
                            amount: amount,
                            month: widget.finance.selectedMonth,
                            year: widget.finance.selectedYear,
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'حفظ',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
