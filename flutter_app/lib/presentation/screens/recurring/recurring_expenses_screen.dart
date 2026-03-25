import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/recurring_expense.dart';

// ─── Screen ───────────────────────────────────────────────────────────────

class RecurringExpensesScreen extends StatefulWidget {
  const RecurringExpensesScreen({super.key});

  @override
  State<RecurringExpensesScreen> createState() =>
      _RecurringExpensesScreenState();
}

class _RecurringExpensesScreenState extends State<RecurringExpensesScreen> {
  String _filter = 'all'; // 'all' | 'active' | 'inactive'

  List<RecurringExpense> _filtered(List<RecurringExpense> items) {
    if (_filter == 'active') return items.where((i) => i.isActive).toList();
    if (_filter == 'inactive') return items.where((i) => !i.isActive).toList();
    return items;
  }

  double _monthlyTotal(List<RecurringExpense> items) {
    return items
        .where((i) => i.isActive)
        .fold(0.0, (s, r) => s + r.monthlyEquivalent);
  }

  String _priorityLabel(double monthlyEquivalent, double total) {
    if (total <= 0) return 'منخفض';
    if (monthlyEquivalent >= total * 0.4) return 'مرتفع';
    if (monthlyEquivalent >= total * 0.15) return 'متوسط';
    return 'منخفض';
  }

  Color _priorityColor(String priority) {
    switch (priority) {
      case 'مرتفع':
        return const Color(0xFFEF4444);
      case 'متوسط':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF22C55E);
    }
  }

  void _toggle(RecurringExpense item) {
    context.read<FinanceProvider>().toggleRecurring(item.id!);
  }

  void _delete(int id) {
    context.read<FinanceProvider>().deleteRecurring(id);
  }

  void _showAddDialog() {
    _showFormDialog(null);
  }

  void _showEditDialog(RecurringExpense item) {
    _showFormDialog(item);
  }

  void _showFormDialog(RecurringExpense? existing) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(
        text: existing != null ? '${existing.amount.toInt()}' : '');
    final catCtrl = TextEditingController(text: existing?.category ?? '');
    String freq = existing?.frequency ?? 'monthly';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  existing == null ? 'إضافة مصروف متكرر' : 'تعديل المصروف',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                  ),
                ),
                const SizedBox(height: 20),
                _FormField(
                    controller: titleCtrl,
                    label: 'الاسم',
                    icon: Icons.label_outline,
                    isDark: isDark),
                const SizedBox(height: 12),
                _FormField(
                    controller: amountCtrl,
                    label: 'المبلغ',
                    icon: Icons.attach_money_rounded,
                    isDark: isDark,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 12),
                _FormField(
                    controller: catCtrl,
                    label: 'الفئة',
                    icon: Icons.category_outlined,
                    isDark: isDark),
                const SizedBox(height: 16),
                Text('التكرار',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.grey.shade700,
                    )),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _FreqChip(
                        label: 'يومي',
                        value: 'daily',
                        selected: freq == 'daily',
                        onTap: () => setS(() => freq = 'daily'),
                        isDark: isDark),
                    const SizedBox(width: 8),
                    _FreqChip(
                        label: 'أسبوعي',
                        value: 'weekly',
                        selected: freq == 'weekly',
                        onTap: () => setS(() => freq = 'weekly'),
                        isDark: isDark),
                    const SizedBox(width: 8),
                    _FreqChip(
                        label: 'شهري',
                        value: 'monthly',
                        selected: freq == 'monthly',
                        onTap: () => setS(() => freq = 'monthly'),
                        isDark: isDark),
                    const SizedBox(width: 8),
                    _FreqChip(
                        label: 'سنوي',
                        value: 'yearly',
                        selected: freq == 'yearly',
                        onTap: () => setS(() => freq = 'yearly'),
                        isDark: isDark),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      final title = titleCtrl.text.trim();
                      final amount =
                          double.tryParse(amountCtrl.text.trim()) ?? 0;
                      final cat = catCtrl.text.trim();
                      if (title.isEmpty || amount <= 0) return;
                      final finance = context.read<FinanceProvider>();
                      if (existing == null) {
                        finance.addRecurring(RecurringExpense(
                          title: title,
                          amount: amount,
                          category: cat.isEmpty ? 'متنوع' : cat,
                          frequency: freq,
                          startDate: DateTime.now(),
                        ));
                      } else {
                        finance.updateRecurring(existing.copyWith(
                          title: title,
                          amount: amount,
                          category: cat.isEmpty ? 'متنوع' : cat,
                          frequency: freq,
                        ));
                      }
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      existing == null ? 'إضافة' : 'حفظ التعديلات',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF);
    final items = finance.recurringExpenses;
    final filtered = _filtered(items);
    final monthlyTotal = _monthlyTotal(items);
    final annualTotal = monthlyTotal * 12;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: CustomScrollView(
          slivers: [
            // ── Header ──
            SliverAppBar(
              expandedHeight: 160,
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
                      colors: [Color(0xFF7C3AED), Color(0xFFDB2777)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        'المصروفات المتكررة',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _HeaderStat(
                            label: 'نشطة',
                            value: '${items.where((i) => i.isActive).length}',
                          ),
                          const SizedBox(width: 16),
                          _HeaderStat(
                            label: 'إجمالي شهري',
                            value:
                                Formatters.currency(monthlyTotal, symbol: sym),
                          ),
                          const SizedBox(width: 16),
                          _HeaderStat(
                            label: 'إجمالي سنوي',
                            value:
                                Formatters.currency(annualTotal, symbol: sym),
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
                    // ── Filter chips ──
                    Row(
                      children: [
                        _FilterChip(
                            label: 'الكل',
                            value: 'all',
                            current: _filter,
                            onTap: () => setState(() => _filter = 'all'),
                            isDark: isDark),
                        const SizedBox(width: 8),
                        _FilterChip(
                            label: 'النشطة',
                            value: 'active',
                            current: _filter,
                            onTap: () => setState(() => _filter = 'active'),
                            isDark: isDark),
                        const SizedBox(width: 8),
                        _FilterChip(
                            label: 'الموقوفة',
                            value: 'inactive',
                            current: _filter,
                            onTap: () => setState(() => _filter = 'inactive'),
                            isDark: isDark),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Subscription Alert ──
                    _SubscriptionAlertBanner(
                      items: items,
                      sym: sym,
                      isDark: isDark,
                    ),

                    // ── List ──
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.surfaceDark : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.repeat_rounded,
                                size: 54,
                                color: isDark
                                    ? Colors.white24
                                    : Colors.grey.shade200),
                            const SizedBox(height: 12),
                            Text(
                              'لا توجد مصروفات متكررة',
                              style: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.grey.shade400),
                            ),
                          ],
                        ),
                      )
                    else
                      ...filtered.map((item) {
                        final me = item.monthlyEquivalent;
                        final priority = _priorityLabel(me, monthlyTotal);
                        return _RecurringTile(
                          item: item,
                          sym: sym,
                          isDark: isDark,
                          priority: priority,
                          priorityColor: _priorityColor(priority),
                          onToggle: () => _toggle(item),
                          onEdit: () => _showEditDialog(item),
                          onDelete: () => _delete(item.id!),
                        );
                      }),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddDialog,
          backgroundColor: AppColors.primary,
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text('إضافة',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

// ─── Recurring Tile ─────────────────────────────────────────────────────────

class _RecurringTile extends StatelessWidget {
  final RecurringExpense item;
  final String sym;
  final bool isDark;
  final String priority;
  final Color priorityColor;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecurringTile({
    required this.item,
    required this.sym,
    required this.isDark,
    required this.priority,
    required this.priorityColor,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.surfaceDark : Colors.white;
    final textMain = isDark ? Colors.white : const Color(0xFF1E1B4B);
    final textSub = isDark ? Colors.white54 : Colors.grey.shade500;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: item.isActive
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.grey.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.repeat_rounded,
            color: item.isActive ? AppColors.primary : Colors.grey,
            size: 22,
          ),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: item.isActive ? textMain : textSub,
            decoration: item.isActive ? null : TextDecoration.lineThrough,
          ),
        ),
        subtitle: Row(
          children: [
            Text(item.category, style: TextStyle(fontSize: 12, color: textSub)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                item.frequencyLabel,
                style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: priorityColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                priority,
                style: TextStyle(
                    fontSize: 10,
                    color: priorityColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.currency(item.amount, symbol: sym),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: item.isActive ? const Color(0xFFEF4444) : textSub,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'toggle') onToggle();
                if (v == 'edit') onEdit();
                if (v == 'delete') onDelete();
              },
              color: surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'toggle',
                  child: Row(
                    children: [
                      Icon(
                        item.isActive
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 18,
                        color: textMain,
                      ),
                      const SizedBox(width: 8),
                      Text(item.isActive ? 'إيقاف مؤقت' : 'تفعيل',
                          style: TextStyle(color: textMain, fontSize: 13)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18, color: textMain),
                      const SizedBox(width: 8),
                      Text('تعديل',
                          style: TextStyle(color: textMain, fontSize: 13)),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline,
                          size: 18, color: Color(0xFFEF4444)),
                      SizedBox(width: 8),
                      Text('حذف',
                          style: TextStyle(
                              color: Color(0xFFEF4444), fontSize: 13)),
                    ],
                  ),
                ),
              ],
              icon: Icon(Icons.more_vert_rounded, color: textSub, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isDark;
  final TextInputType? keyboardType;

  const _FormField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.isDark,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textDirection: TextDirection.rtl,
      style: TextStyle(
          color: isDark ? Colors.white : const Color(0xFF1E1B4B), fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon,
            size: 20, color: isDark ? Colors.white38 : Colors.grey.shade500),
        filled: true,
        fillColor:
            isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade50,
        labelStyle: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white38 : Colors.grey.shade500),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}

class _FreqChip extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _FreqChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white60 : Colors.grey.shade600),
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final VoidCallback onTap;
  final bool isDark;

  const _FilterChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final selected = current == value;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.surfaceDark : Colors.white),
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white60 : Colors.grey.shade600),
          ),
        ),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}

// ─── Subscription Alert Banner ──────────────────────────────────────────────

class _SubscriptionAlertBanner extends StatelessWidget {
  final List<RecurringExpense> items;
  final String sym;
  final bool isDark;
  const _SubscriptionAlertBanner({
    required this.items,
    required this.sym,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Items due in the next 3 days
    final upcoming = items.where((item) {
      if (!item.isActive) return false;
      int nextDay;
      if (item.frequency == 'monthly') {
        nextDay = item.startDate.day;
        final dueDate = DateTime(now.year, now.month, nextDay);
        final diff = dueDate.difference(now).inDays;
        return diff >= 0 && diff <= 3;
      }
      return false;
    }).toList();

    if (upcoming.isEmpty) return const SizedBox();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3B1F0B) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.notifications_active_rounded,
                color: Color(0xFFF59E0B), size: 20),
            const SizedBox(width: 8),
            Text(
              '⏰ اشتراكات قادمة خلال 3 أيام',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: isDark ? Colors.white : const Color(0xFF92400E),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          ...upcoming.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  const SizedBox(width: 28),
                  Text('• ${item.title}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark ? Colors.white70 : const Color(0xFF92400E),
                      )),
                  const Spacer(),
                  Text(
                    Formatters.currency(item.amount, symbol: sym),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFFD97706),
                    ),
                  ),
                ]),
              )),
        ],
      ),
    );
  }
}
