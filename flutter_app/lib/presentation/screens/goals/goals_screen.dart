import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/savings_goal.dart';
import '../../widgets/voice_text_field.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goals = finance.goals;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
      body: CustomScrollView(
        slivers: [
          // ── Hero Header ──
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: AppColors.incomeGradient,
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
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
                      const Icon(Icons.flag_rounded,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'أهداف الادخار',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Formatters.currency(finance.totalSaved, symbol: sym),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'من أصل ${Formatters.currency(finance.totalGoalTarget, symbol: sym)}  •  ${goals.length} هدف',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  if (finance.totalGoalTarget > 0)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: finance.totalGoalTarget > 0
                            ? (finance.totalSaved / finance.totalGoalTarget)
                                .clamp(0.0, 1.0)
                            : 0.0,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.white),
                        minHeight: 10,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── Tabs: نشطة / مكتملة ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            sliver: goals.isEmpty
                ? const SliverToBoxAdapter(child: _EmptyState())
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final g = goals[i];
                        return _GoalCard(
                          goal: g,
                          isDark: isDark,
                          sym: sym,
                          onDeposit: () => _showDepositSheet(context, g),
                          onWithdraw: () => _showWithdrawSheet(context, g),
                          onEdit: () => _showSheet(context, existing: g),
                          onDelete: () =>
                              _confirmDelete(context, finance, g.id!),
                        );
                      },
                      childCount: goals.length,
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'goals_fab',
        onPressed: () => _showSheet(context),
        backgroundColor: AppColors.successLight,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'هدف جديد',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _showSheet(BuildContext context, {SavingsGoal? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddGoalSheet(existing: existing),
    );
  }

  void _showDepositSheet(BuildContext context, SavingsGoal goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DepositSheet(goal: goal),
    );
  }

  void _showWithdrawSheet(BuildContext context, SavingsGoal goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WithdrawSheet(goal: goal),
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
          title: const Text('حذف الهدف'),
          content: const Text('هل أنت متأكد من حذف هذا الهدف؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                finance.deleteGoal(id);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('حذف', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Goal Card ───────────────────────────────────────────────────────────────

class _GoalCard extends StatelessWidget {
  final SavingsGoal goal;
  final bool isDark;
  final String sym;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalCard({
    required this.goal,
    required this.isDark,
    required this.sym,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onEdit,
    required this.onDelete,
  });

  String _predictionText() {
    if (goal.isCompleted) return '';
    final created = DateTime.tryParse(goal.createdAt);
    if (created == null || goal.savedAmount <= 0) {
      return 'ابدأ بالإيداع لمعرفة التوقع';
    }
    final daysSinceStart = DateTime.now().difference(created).inDays;
    if (daysSinceStart < 1) return 'أضف مبالغ لتقدير الموعد';
    final dailyRate = goal.savedAmount / daysSinceStart;
    final daysRemaining = (goal.remaining / dailyRate).ceil();
    if (daysRemaining > 365) {
      final months = (daysRemaining / 30).ceil();
      return 'متوقع الوصول خلال $months شهر';
    }
    final target = DateTime.now().add(Duration(days: daysRemaining));
    return 'متوقع الوصول: ${target.day}/${target.month}/${target.year}';
  }

  String _milestoneText() {
    final pct = goal.progressPercent * 100;
    if (pct >= 100) return '🏆 مبروك! تم تحقيق الهدف';
    if (pct >= 75) {
      return '🔥 أنت قريب جداً! باقي ${(100 - pct).toStringAsFixed(0)}%';
    }
    if (pct >= 50) return '💪 أكملت النصف! استمر';
    if (pct >= 25) return '⭐ أتممت الربع الأول';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final color = goal.isCompleted ? AppColors.successLight : AppColors.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.2),
                        color.withValues(alpha: 0.06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      goal.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              goal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (goal.isCompleted)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.successLight
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '✅ مكتمل',
                                style: TextStyle(
                                  color: AppColors.successLight,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'المستهدف: ${Formatters.currency(goal.targetAmount, symbol: sym)}',
                        style: const TextStyle(
                            color: AppColors.textHint, fontSize: 12),
                      ),
                      if (goal.deadline != null)
                        Text(
                          'الموعد النهائي: ${Formatters.date(goal.deadline!)}',
                          style: const TextStyle(
                              color: AppColors.textHint, fontSize: 11),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.currency(goal.savedAmount, symbol: sym),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${(goal.progressPercent * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Milestone markers
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: goal.progressPercent,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 8,
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    children: [
                      for (final m in [0.25, 0.5, 0.75])
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              width: 2,
                              height: 8,
                              color: goal.progressPercent >= m
                                  ? Colors.white.withValues(alpha: 0.6)
                                  : Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Milestone text
            if (_milestoneText().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  _milestoneText(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: goal.progressPercent >= 0.75
                        ? AppColors.successLight
                        : AppColors.primary,
                  ),
                ),
              ),
            // Prediction text
            if (!goal.isCompleted)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded,
                        size: 13,
                        color: isDark ? Colors.white38 : AppColors.textHint),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _predictionText(),
                        style: TextStyle(
                            fontSize: 10,
                            color:
                                isDark ? Colors.white38 : AppColors.textHint),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'متبقي: ${Formatters.currency(goal.remaining, symbol: sym)}',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.textHint),
                ),
                Row(
                  children: [
                    if (!goal.isCompleted)
                      _ActionBtn(
                        icon: Icons.add_circle_outline_rounded,
                        label: 'إضافة',
                        color: AppColors.successLight,
                        onTap: onDeposit,
                      ),
                    if (goal.savedAmount > 0) ...[
                      const SizedBox(width: 6),
                      _ActionBtn(
                        icon: Icons.remove_circle_outline_rounded,
                        label: 'سحب',
                        color: AppColors.warningLight,
                        onTap: onWithdraw,
                      ),
                    ],
                    const SizedBox(width: 6),
                    _ActionBtn(
                      icon: Icons.edit_outlined,
                      label: 'تعديل',
                      color: AppColors.primary,
                      onTap: onEdit,
                    ),
                    const SizedBox(width: 6),
                    _ActionBtn(
                      icon: Icons.delete_outline_rounded,
                      label: 'حذف',
                      color: AppColors.error,
                      onTap: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ── Empty State ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05), blurRadius: 12)
              ],
      ),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.incomeGradient),
              borderRadius: BorderRadius.circular(24),
            ),
            child:
                const Icon(Icons.flag_rounded, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 16),
          const Text(
            'لا توجد أهداف ادخار',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 8),
          const Text(
            'ابدأ بتحديد هدفك الأول\nسواء كان رحلة أو جهاز أو منزل',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Add/Edit Goal Sheet ──────────────────────────────────────────────────────

class AddGoalSheet extends StatefulWidget {
  final SavingsGoal? existing;
  const AddGoalSheet({super.key, this.existing});

  @override
  State<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<AddGoalSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _targetCtrl;
  String _icon = '🎯';
  DateTime? _deadline;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _targetCtrl = TextEditingController(
        text: e != null ? e.targetAmount.toStringAsFixed(2) : '');
    if (e != null) {
      _icon = e.icon;
      _deadline = e.deadline;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEdit = widget.existing != null;
    final settings = context.read<SettingsProvider>();
    final sym = settings.currencySymbol;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 8,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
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
                        gradient: const LinearGradient(
                            colors: AppColors.incomeGradient),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          const Icon(Icons.flag, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isEdit ? 'تعديل الهدف' : 'هدف ادخار جديد',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Icon picker
                Text('اختر رمزاً',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SavingsGoal.predefinedIcons.map((icon) {
                    final selected = _icon == icon;
                    return GestureDetector(
                      onTap: () => setState(() => _icon = icon),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.successLight.withValues(alpha: 0.15)
                              : Colors.grey.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.successLight
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child:
                              Text(icon, style: const TextStyle(fontSize: 20)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                VoiceTextField(
                  controller: _nameCtrl,
                  label: 'اسم الهدف',
                  prefixIcon: Icons.label_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'أدخل اسم الهدف' : null,
                ),
                const SizedBox(height: 12),
                VoiceTextField(
                  controller: _targetCtrl,
                  label: 'المبلغ المستهدف ($sym)',
                  prefixIcon: Icons.flag_outlined,
                  isNumberField: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'أدخل المبلغ';
                    final n = double.tryParse(v);
                    if (n == null || n <= 0) return 'مبلغ غير صحيح';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.info.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.calendar_month_outlined,
                        color: AppColors.info, size: 20),
                  ),
                  title: Text(
                    _deadline != null
                        ? 'الموعد النهائي: ${Formatters.date(_deadline!)}'
                        : 'تحديد موعد نهائي (اختياري)',
                    style: const TextStyle(fontSize: 14),
                  ),
                  trailing: _deadline != null
                      ? IconButton(
                          icon: const Icon(Icons.close,
                              color: AppColors.error, size: 18),
                          onPressed: () => setState(() => _deadline = null),
                        )
                      : null,
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                      locale: const Locale('ar'),
                    );
                    if (d != null) setState(() => _deadline = d);
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.successLight,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      isEdit ? 'حفظ التعديلات' : 'إضافة الهدف',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();
    final g = SavingsGoal(
      id: widget.existing?.id,
      name: _nameCtrl.text.trim(),
      icon: _icon,
      targetAmount: double.parse(_targetCtrl.text),
      savedAmount: widget.existing?.savedAmount ?? 0,
      deadline: _deadline,
      createdAt: DateTime.now().toIso8601String(),
    );
    if (widget.existing != null) {
      finance.updateGoal(g);
    } else {
      finance.addGoal(g);
    }
    Navigator.pop(context);
  }
}

// ── Deposit Sheet ─────────────────────────────────────────────────────────────

class _DepositSheet extends StatefulWidget {
  final SavingsGoal goal;
  const _DepositSheet({required this.goal});

  @override
  State<_DepositSheet> createState() => _DepositSheetState();
}

class _DepositSheetState extends State<_DepositSheet> {
  final _ctrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = context.read<SettingsProvider>().currencySymbol;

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
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Text(
                '${widget.goal.icon}  إضافة مبلغ للهدف',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'المتبقي: ${Formatters.currency(widget.goal.remaining, symbol: sym)}',
                style: const TextStyle(color: AppColors.textHint, fontSize: 13),
              ),
              const SizedBox(height: 20),
              VoiceTextField(
                controller: _ctrl,
                label: 'المبلغ',
                prefixIcon: Icons.add_circle_outline,
                isNumberField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'أدخل المبلغ';
                  final n = double.tryParse(v);
                  if (n == null || n <= 0) return 'مبلغ غير صحيح';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    context.read<FinanceProvider>().depositToGoal(
                        widget.goal.id!, double.parse(_ctrl.text));
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.successLight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'إضافة',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Withdraw Sheet ────────────────────────────────────────────────────────────

class _WithdrawSheet extends StatefulWidget {
  final SavingsGoal goal;
  const _WithdrawSheet({required this.goal});

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final _ctrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = context.read<SettingsProvider>().currencySymbol;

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
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Text(
                '${widget.goal.icon}  سحب مبلغ من الهدف',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'الرصيد الحالي: ${Formatters.currency(widget.goal.savedAmount, symbol: sym)}',
                style: const TextStyle(color: AppColors.textHint, fontSize: 13),
              ),
              const SizedBox(height: 20),
              VoiceTextField(
                controller: _ctrl,
                label: 'مبلغ السحب',
                prefixIcon: Icons.remove_circle_outline,
                isNumberField: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'أدخل المبلغ';
                  final n = double.tryParse(v);
                  if (n == null || n <= 0) return 'مبلغ غير صحيح';
                  if (n > widget.goal.savedAmount) {
                    return 'المبلغ أكبر من الرصيد';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    context.read<FinanceProvider>().withdrawFromGoal(
                        widget.goal.id!, double.parse(_ctrl.text));
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warningLight,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'سحب',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
