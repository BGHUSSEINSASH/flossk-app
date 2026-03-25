import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/deduction.dart';
import '../../widgets/voice_text_field.dart';

class DeductionsScreen extends StatelessWidget {
  const DeductionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalFixed = finance.activeDeductions
        .where((d) => d.amountType == 'fixed')
        .fold(0.0, (s, d) => s + d.amount);
    final totalPct = finance.activeDeductions
        .where((d) => d.amountType == 'percentage')
        .fold(0.0, (s, d) => s + d.amount);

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
                  colors: AppColors.deductionGradient,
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
                      const Icon(Icons.remove_circle_outline,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'الاستقطاعات الشهرية',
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
                    Formatters.currency(finance.totalMonthlyDeductions,
                        symbol: sym),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${finance.activeDeductions.length} استقطاع نشط  •  ${Formatters.percentage(finance.deductionPercentage)} من الراتب',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _StatPill(
                        label: 'مبالغ ثابتة',
                        value: Formatters.currency(totalFixed, symbol: sym),
                        icon: Icons.lock_outline,
                      ),
                      const SizedBox(width: 12),
                      _StatPill(
                        label: 'نسب مئوية',
                        value: '${totalPct.toStringAsFixed(1)}%',
                        icon: Icons.percent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── What-if Simulator Card ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _WhatIfCard(finance: finance, sym: sym, isDark: isDark),
            ),
          ),

          // ── List ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            sliver: finance.deductions.isEmpty
                ? const SliverToBoxAdapter(child: _EmptyState())
                : SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final d = finance.deductions[i];
                        return _DeductionCard(
                          deduction: d,
                          salary: finance.totalMonthlyIncome,
                          symbol: sym,
                          isDark: isDark,
                          onEdit: () => _showSheet(context, existing: d),
                          onDelete: () =>
                              _confirmDelete(context, finance, d.id!),
                        );
                      },
                      childCount: finance.deductions.length,
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'deductions_fab',
        onPressed: () => _showSheet(context),
        backgroundColor: AppColors.warningLight,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'إضافة استقطاع',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  void _showSheet(BuildContext context, {Deduction? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddDeductionSheet(existing: existing),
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
          title: const Text('حذف الاستقطاع'),
          content: const Text('هل أنت متأكد من حذف هذا الاستقطاع؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                finance.deleteDeduction(id);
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

// ── Stat Pill ──────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatPill(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 10)),
                  Text(value,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Deduction Card ──────────────────────────────────────────────────────────

class _DeductionCard extends StatelessWidget {
  final Deduction deduction;
  final double salary;
  final String symbol;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DeductionCard({
    required this.deduction,
    required this.salary,
    required this.symbol,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final actualAmount = deduction.computeAmount(salary);
    final isFixed = deduction.amountType == 'fixed';
    const color = AppColors.warningLight;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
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
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.18),
                        color.withValues(alpha: 0.06)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.remove_circle_rounded,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        deduction.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _Tag(
                            label: isFixed
                                ? 'ثابت'
                                : '${deduction.amount.toStringAsFixed(1)}%',
                            color: isFixed ? AppColors.info : AppColors.accent,
                          ),
                          const SizedBox(width: 6),
                          _Tag(
                            label: deduction.category,
                            color: color,
                          ),
                          const SizedBox(width: 6),
                          _Tag(
                            label: deduction.isActive ? 'نشط' : 'موقوف',
                            color: deduction.isActive
                                ? AppColors.successLight
                                : AppColors.textHint,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.currency(actualAmount, symbol: symbol),
                      style: const TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'يوم ${deduction.deductDay}',
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _ActionBtn(
                  icon: Icons.edit_outlined,
                  label: 'تعديل',
                  color: AppColors.primary,
                  onTap: onEdit,
                ),
                const SizedBox(width: 8),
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
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag({required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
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
  const _ActionBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ── What-If Simulator ───────────────────────────────────────────────────────

class _WhatIfCard extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _WhatIfCard(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    if (finance.deductions.isEmpty) return const SizedBox.shrink();

    final income = finance.totalMonthlyIncome;
    final currentNet = finance.netIncome;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.info.withValues(alpha: 0.08),
            AppColors.info.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.calculate_outlined,
                    color: AppColors.info, size: 20),
              ),
              const SizedBox(width: 10),
              Text('محاكي ماذا لو؟',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 12),
          Text('اضغط على اسم الاستقطاع لمعرفة تأثير إلغائه',
              style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : AppColors.textHint)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: finance.activeDeductions.map((d) {
              final amount = d.computeAmount(income);
              final newNet = currentNet + amount;
              final saving = amount;
              return GestureDetector(
                onTap: () => _showWhatIfDialog(context, d.name, amount,
                    currentNet, newNet, saving, isDark),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 6)
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(d.name,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.textPrimary)),
                      const SizedBox(width: 6),
                      Text(
                        '+${Formatters.currency(amount, symbol: sym)}',
                        style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.successLight,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _showWhatIfDialog(BuildContext context, String name, double amount,
      double currentNet, double newNet, double saving, bool isDark) {
    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.lightbulb_outlined,
                  color: AppColors.warningLight, size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text('ماذا لو ألغيت "$name"؟')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WhatIfRow(
                  label: 'صافي الراتب الحالي',
                  value: Formatters.currency(currentNet, symbol: sym),
                  color: AppColors.textPrimary),
              const SizedBox(height: 8),
              _WhatIfRow(
                  label: 'صافي الراتب الجديد',
                  value: Formatters.currency(newNet, symbol: sym),
                  color: AppColors.successLight),
              const SizedBox(height: 8),
              _WhatIfRow(
                  label: 'التوفير الشهري',
                  value: Formatters.currency(saving, symbol: sym),
                  color: AppColors.primary),
              const SizedBox(height: 4),
              _WhatIfRow(
                  label: 'التوفير السنوي',
                  value: Formatters.currency(saving * 12, symbol: sym),
                  color: AppColors.accent),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسناً'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatIfRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _WhatIfRow(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        Text(value,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: color)),
      ],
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
              gradient:
                  const LinearGradient(colors: AppColors.deductionGradient),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.remove_circle_outline,
                size: 40, color: Colors.white),
          ),
          const SizedBox(height: 16),
          const Text(
            'لا توجد استقطاعات',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          const SizedBox(height: 8),
          const Text(
            'اضغط + لإضافة استقطاعاتك\nالشهرية مثل التأمين والضرائب',
            style: TextStyle(color: AppColors.textHint, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Add/Edit Sheet ────────────────────────────────────────────────────────

class AddDeductionSheet extends StatefulWidget {
  final Deduction? existing;
  const AddDeductionSheet({super.key, this.existing});

  @override
  State<AddDeductionSheet> createState() => _AddDeductionSheetState();
}

class _AddDeductionSheetState extends State<AddDeductionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  String _amountType = 'fixed';
  String _category = 'أخرى';
  int _deductDay = 1;
  String _frequency = 'monthly';
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(2) : '',
    );
    if (e != null) {
      _amountType = e.amountType;
      _category = e.category;
      _deductDay = e.deductDay;
      _frequency = e.frequency;
      _isActive = e.isActive;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEdit = widget.existing != null;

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
                            colors: AppColors.deductionGradient),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.remove_circle,
                          color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isEdit ? 'تعديل الاستقطاع' : 'إضافة استقطاع',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                VoiceTextField(
                  controller: _nameCtrl,
                  label: 'اسم الاستقطاع',
                  prefixIcon: Icons.label_outline,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'أدخل اسم الاستقطاع' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _amountType = 'fixed'),
                        child: _AmountTypeChip(
                          label: 'مبلغ ثابت',
                          icon: Icons.attach_money,
                          selected: _amountType == 'fixed',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _amountType = 'percentage'),
                        child: _AmountTypeChip(
                          label: 'نسبة مئوية',
                          icon: Icons.percent,
                          selected: _amountType == 'percentage',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                VoiceTextField(
                  controller: _amountCtrl,
                  label: _amountType == 'fixed' ? 'المبلغ' : 'النسبة (%)',
                  prefixIcon: _amountType == 'fixed'
                      ? Icons.monetization_on_outlined
                      : Icons.percent,
                  isNumberField: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'أدخل القيمة';
                    final n = double.tryParse(v);
                    if (n == null) return 'قيمة غير صحيحة';
                    if (_amountType == 'percentage' && (n < 0 || n > 100)) {
                      return 'النسبة بين 0 و 100';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'نوع الاستقطاع',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: Deduction.predefinedCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _frequency,
                  decoration: const InputDecoration(
                    labelText: 'التكرار',
                    prefixIcon: Icon(Icons.repeat),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'monthly', child: Text('شهري')),
                    DropdownMenuItem(value: 'yearly', child: Text('سنوي')),
                    DropdownMenuItem(value: 'weekly', child: Text('أسبوعي')),
                  ],
                  onChanged: (v) =>
                      setState(() => _frequency = v ?? _frequency),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('يوم الخصم: ', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    DropdownButton<int>(
                      value: _deductDay,
                      underline: const SizedBox(),
                      items: List.generate(31, (i) => i + 1)
                          .map((d) =>
                              DropdownMenuItem(value: d, child: Text('$d')))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _deductDay = v ?? _deductDay),
                    ),
                  ],
                ),
                SwitchListTile(
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                  title: const Text('استقطاع نشط'),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warningLight,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      isEdit ? 'حفظ التعديلات' : 'إضافة',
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
    final d = Deduction(
      id: widget.existing?.id,
      name: _nameCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text),
      amountType: _amountType,
      category: _category,
      deductDay: _deductDay,
      frequency: _frequency,
      isActive: _isActive,
    );
    if (widget.existing != null) {
      finance.updateDeduction(d);
    } else {
      finance.addDeduction(d);
    }
    Navigator.pop(context);
  }
}

class _AmountTypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;

  const _AmountTypeChip({
    required this.label,
    required this.icon,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.warningLight.withValues(alpha: 0.1)
            : Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? AppColors.warningLight : Colors.grey.shade300,
          width: selected ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              size: 18,
              color: selected ? AppColors.warningLight : AppColors.textHint),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color:
                  selected ? AppColors.warningLight : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
