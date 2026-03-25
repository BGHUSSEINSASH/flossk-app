import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  String _filter = 'all'; // all | income | expense | transfer | debt

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final transactions = _buildTransactions(finance);
    final filtered = _filter == 'all'
        ? transactions
        : transactions.where((t) => t.type == _filter).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
        body: CustomScrollView(
          slivers: [
            // ── Header ──
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0EA5E9), Color(0xFF6366F1)],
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
                        const Icon(Icons.receipt_long_rounded,
                            color: Colors.white70, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'سجل المعاملات',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _StatBadge(
                          label: 'إجمالي العمليات',
                          value: '${transactions.length}',
                        ),
                        const SizedBox(width: 12),
                        _StatBadge(
                          label: 'الوارد',
                          value: Formatters.currency(
                            transactions
                                .where((t) => t.isIncoming)
                                .fold(0.0, (s, t) => s + t.amount),
                            symbol: sym,
                          ),
                        ),
                        const SizedBox(width: 12),
                        _StatBadge(
                          label: 'الصادر',
                          value: Formatters.currency(
                            transactions
                                .where((t) => !t.isIncoming)
                                .fold(0.0, (s, t) => s + t.amount),
                            symbol: sym,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ── Filter Chips ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                          label: 'الكل',
                          value: 'all',
                          current: _filter,
                          onTap: () => setState(() => _filter = 'all'),
                          isDark: isDark),
                      const SizedBox(width: 8),
                      _FilterChip(
                          label: 'دخل',
                          value: 'income',
                          current: _filter,
                          onTap: () => setState(() => _filter = 'income'),
                          isDark: isDark),
                      const SizedBox(width: 8),
                      _FilterChip(
                          label: 'مصروفات',
                          value: 'expense',
                          current: _filter,
                          onTap: () => setState(() => _filter = 'expense'),
                          isDark: isDark),
                      const SizedBox(width: 8),
                      _FilterChip(
                          label: 'تحويلات',
                          value: 'transfer',
                          current: _filter,
                          onTap: () => setState(() => _filter = 'transfer'),
                          isDark: isDark),
                      const SizedBox(width: 8),
                      _FilterChip(
                          label: 'ديون',
                          value: 'debt',
                          current: _filter,
                          onTap: () => setState(() => _filter = 'debt'),
                          isDark: isDark),
                    ],
                  ),
                ),
              ),
            ),

            // ── Transaction List ──
            if (filtered.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_long_rounded,
                          size: 60,
                          color:
                              isDark ? Colors.white24 : Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text('لا توجد معاملات',
                          style: TextStyle(
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade500,
                              fontSize: 16)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final t = filtered[i];
                      final showDate = i == 0 ||
                          _dateKey(filtered[i - 1].date) != _dateKey(t.date);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showDate)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 16, bottom: 8),
                              child: Text(
                                _formatDate(t.date),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: isDark
                                      ? Colors.white54
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ),
                          _TransactionTile(
                              transaction: t, sym: sym, isDark: isDark),
                        ],
                      );
                    },
                    childCount: filtered.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  String _formatDate(DateTime d) {
    const months = [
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
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return 'اليوم';
    }
    if (d.year == now.year && d.month == now.month && d.day == now.day - 1) {
      return 'أمس';
    }
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  List<_Transaction> _buildTransactions(FinanceProvider finance) {
    final List<_Transaction> all = [];

    // Expenses
    for (final e in finance.expenses) {
      all.add(_Transaction(
        title: e.title,
        subtitle: e.category,
        amount: e.amount,
        date: e.date,
        type: 'expense',
        icon: Icons.shopping_cart_rounded,
        color: const Color(0xFFEF4444),
        isIncoming: false,
      ));
    }

    // Transfers
    for (final t in finance.transfers) {
      final from = finance.getWalletById(t.fromWalletId);
      final to = finance.getWalletById(t.toWalletId);
      all.add(_Transaction(
        title: 'تحويل',
        subtitle: '${from?.name ?? "?"} ← ${to?.name ?? "?"}',
        amount: t.amount,
        date: t.date,
        type: 'transfer',
        icon: Icons.swap_horiz_rounded,
        color: const Color(0xFF3B82F6),
        isIncoming: false,
      ));
    }

    // Debts
    for (final d in finance.debts) {
      all.add(_Transaction(
        title: d.type == 'owed_to_me' ? 'دين لي' : 'دين عليّ',
        subtitle: d.personName,
        amount: d.amount,
        date: d.createdAt,
        type: 'debt',
        icon: Icons.handshake_rounded,
        color: const Color(0xFFF59E0B),
        isIncoming: d.type == 'owed_to_me',
      ));
    }

    // Income sources as monthly entries
    for (final s in finance.activeIncomeSources) {
      all.add(_Transaction(
        title: s.name,
        subtitle: s.typeLabel,
        amount: s.amount,
        date: DateTime(DateTime.now().year, DateTime.now().month, s.payDay),
        type: 'income',
        icon: Icons.trending_up_rounded,
        color: const Color(0xFF10B981),
        isIncoming: true,
      ));
    }

    all.sort((a, b) => b.date.compareTo(a.date));
    return all;
  }
}

// ── Models ───────────────────────────────────────────────────────────────────

class _Transaction {
  final String title;
  final String subtitle;
  final double amount;
  final DateTime date;
  final String type; // income | expense | transfer | debt
  final IconData icon;
  final Color color;
  final bool isIncoming;

  _Transaction({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.date,
    required this.type,
    required this.icon,
    required this.color,
    required this.isIncoming,
  });
}

// ── Widgets ──────────────────────────────────────────────────────────────────

class _StatBadge extends StatelessWidget {
  final String label;
  final String value;
  const _StatBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
          ],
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
                      blurRadius: 8)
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

class _TransactionTile extends StatelessWidget {
  final _Transaction transaction;
  final String sym;
  final bool isDark;
  const _TransactionTile(
      {required this.transaction, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
              color: t.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(t.icon, color: t.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    )),
                const SizedBox(height: 2),
                Text(t.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : Colors.grey.shade500,
                    )),
              ],
            ),
          ),
          Text(
            '${t.isIncoming ? "+" : "-"}${Formatters.currency(t.amount, symbol: sym)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: t.isIncoming
                  ? const Color(0xFF10B981)
                  : const Color(0xFFEF4444),
            ),
          ),
        ],
      ),
    );
  }
}
