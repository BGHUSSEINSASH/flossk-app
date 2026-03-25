import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/wallet.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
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
          // ── Hero Header ──
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 52, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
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
                    const Text('المحافظ والحسابات',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500)),
                  ]),
                  const SizedBox(height: 12),
                  Text(
                    Formatters.currency(finance.totalWalletBalance,
                        symbol: sym),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${finance.activeWallets.length} محفظة نشطة',
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    _StatPill(
                      label: 'ديون لي',
                      value: Formatters.currency(finance.totalOwedToMe,
                          symbol: sym),
                      icon: Icons.arrow_downward_rounded,
                      color: const Color(0xFF22C55E),
                    ),
                    const SizedBox(width: 12),
                    _StatPill(
                      label: 'ديون عليّ',
                      value:
                          Formatters.currency(finance.totalIOwe, symbol: sym),
                      icon: Icons.arrow_upward_rounded,
                      color: const Color(0xFFEF4444),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          // ── Tabs ──
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabCtrl,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textHint,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: const [
                  Tab(text: 'المحافظ'),
                  Tab(text: 'التحويلات'),
                  Tab(text: 'الديون'),
                ],
              ),
              isDark,
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _WalletsTab(finance: finance, sym: sym, isDark: isDark),
            _TransfersTab(finance: finance, sym: sym, isDark: isDark),
            _DebtsTab(finance: finance, sym: sym, isDark: isDark),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'wallet_fab',
        onPressed: () => _showAddMenu(context),
        backgroundColor: const Color(0xFF7C3AED),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('إضافة',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
    );
  }

  void _showAddMenu(BuildContext context) {
    final idx = _tabCtrl.index;
    if (idx == 0) {
      _showAddWalletSheet(context);
    } else if (idx == 1) {
      _showTransferSheet(context);
    } else {
      _showAddDebtSheet(context);
    }
  }

  void _showAddWalletSheet(BuildContext context, {Wallet? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddWalletSheet(existing: existing),
    );
  }

  void _showTransferSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _TransferSheet(),
    );
  }

  void _showAddDebtSheet(BuildContext context, {Debt? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddDebtSheet(existing: existing),
    );
  }
}

// ─── Stat Pill ──────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatPill(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ]),
      ),
    );
  }
}

// ─── Tab Delegate ───────────────────────────────────────────────────────────

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final bool isDark;
  const _TabBarDelegate(this.tabBar, this.isDark);

  @override
  double get minExtent => tabBar.preferredSize.height + 1;
  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(BuildContext context, double s, bool o) {
    return Container(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate old) => isDark != old.isDark;
}

// ─── Wallets Tab ────────────────────────────────────────────────────────────

class _WalletsTab extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _WalletsTab(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final wallets = finance.wallets;
    if (wallets.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_outlined,
                size: 64,
                color: isDark ? Colors.white24 : Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('لا توجد محافظ بعد',
                style: TextStyle(
                    color: isDark ? Colors.white38 : AppColors.textHint,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('أضف محفظة أو حساب ماستر كارد للبدء',
                style: TextStyle(
                    color: isDark ? Colors.white24 : AppColors.textHint,
                    fontSize: 13)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: wallets.length,
      itemBuilder: (_, i) => _WalletCard(
        wallet: wallets[i],
        sym: sym,
        isDark: isDark,
        onDeposit: () => _showAmountSheet(context, wallets[i], true),
        onWithdraw: () => _showAmountSheet(context, wallets[i], false),
        onDelete: () => finance.deleteWallet(wallets[i].id!),
      ),
    );
  }

  void _showAmountSheet(BuildContext ctx, Wallet wallet, bool isDeposit) {
    final ctrl = TextEditingController();
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                isDeposit ? 'إيداع في ${wallet.name}' : 'سحب من ${wallet.name}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                  'الرصيد الحالي: ${Formatters.currency(wallet.balance, symbol: sym)}',
                  style: TextStyle(
                      color: isDark ? Colors.white60 : AppColors.textSecondary,
                      fontSize: 13)),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  hintText: 'المبلغ',
                  suffixText: sym,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    final amount = double.tryParse(ctrl.text.trim());
                    if (amount == null || amount <= 0) return;
                    final finance = ctx.read<FinanceProvider>();
                    if (isDeposit) {
                      finance.depositToWallet(wallet.id!, amount);
                    } else {
                      finance.withdrawFromWallet(wallet.id!, amount);
                    }
                    Navigator.pop(c);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDeposit
                        ? AppColors.successLight
                        : AppColors.errorLight,
                  ),
                  child: Text(isDeposit ? 'إيداع' : 'سحب',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Wallet Card ────────────────────────────────────────────────────────────

class _WalletCard extends StatelessWidget {
  final Wallet wallet;
  final String sym;
  final bool isDark;
  final VoidCallback onDeposit, onWithdraw, onDelete;
  const _WalletCard({
    required this.wallet,
    required this.sym,
    required this.isDark,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onDelete,
  });

  Color _parseColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.parse(hex, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(wallet.color);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.1),
                color.withValues(alpha: 0.05)
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(wallet.icon, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(wallet.name,
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color:
                              isDark ? Colors.white : const Color(0xFF1E1B4B))),
                  Text(wallet.typeLabel,
                      style: TextStyle(
                          color:
                              isDark ? Colors.white54 : AppColors.textSecondary,
                          fontSize: 12)),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'delete') onDelete();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'delete', child: Text('حذف')),
              ],
              child: Icon(Icons.more_vert,
                  color: isDark ? Colors.white38 : AppColors.textHint),
            ),
          ]),
        ),
        // Balance
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الرصيد',
                  style: TextStyle(color: AppColors.textHint, fontSize: 13)),
              Text(Formatters.currency(wallet.balance, symbol: sym),
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color:
                          wallet.balance >= 0 ? color : AppColors.errorLight)),
            ],
          ),
        ),
        // Actions
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onDeposit,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('إيداع'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.successLight,
                  side: const BorderSide(color: AppColors.successLight),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onWithdraw,
                icon: const Icon(Icons.remove_rounded, size: 18),
                label: const Text('سحب'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.errorLight,
                  side: const BorderSide(color: AppColors.errorLight),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

// ─── Transfers Tab ──────────────────────────────────────────────────────────

class _TransfersTab extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _TransfersTab(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final transfers = finance.transfers;
    if (transfers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swap_horiz_rounded,
                size: 64,
                color: isDark ? Colors.white24 : Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('لا توجد تحويلات بعد',
                style: TextStyle(
                    color: isDark ? Colors.white38 : AppColors.textHint,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: transfers.length,
      itemBuilder: (_, i) {
        final t = transfers[i];
        final from = finance.getWalletById(t.fromWalletId);
        final to = finance.getWalletById(t.toWalletId);
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.swap_horiz_rounded,
                  color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${from?.name ?? "محفظة"} → ${to?.name ?? "محفظة"}',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF1E1B4B)),
                  ),
                  if (t.note != null && t.note!.isNotEmpty)
                    Text(t.note!,
                        style: TextStyle(
                            color: isDark ? Colors.white38 : AppColors.textHint,
                            fontSize: 12)),
                  Text(
                    '${t.date.day}/${t.date.month}/${t.date.year}',
                    style: TextStyle(
                        color: isDark ? Colors.white38 : AppColors.textHint,
                        fontSize: 11),
                  ),
                ],
              ),
            ),
            Text(Formatters.currency(t.amount, symbol: sym),
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.primary)),
          ]),
        );
      },
    );
  }
}

// ─── Debts Tab ──────────────────────────────────────────────────────────────

class _DebtsTab extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _DebtsTab(
      {required this.finance, required this.sym, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final debts = finance.debts;
    if (debts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.handshake_outlined,
                size: 64,
                color: isDark ? Colors.white24 : Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('لا توجد ديون مسجلة',
                style: TextStyle(
                    color: isDark ? Colors.white38 : AppColors.textHint,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: debts.length,
      itemBuilder: (_, i) {
        final d = debts[i];
        final isOwedToMe = d.type == 'owed_to_me';
        final color =
            isOwedToMe ? AppColors.successLight : AppColors.errorLight;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isOwedToMe
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: color,
                ),
              ),
              title: Text(d.personName,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1E1B4B))),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.typeLabel,
                      style: TextStyle(color: color, fontSize: 12)),
                  if (d.note != null && d.note!.isNotEmpty)
                    Text(d.note!,
                        style: TextStyle(
                            color: isDark ? Colors.white38 : AppColors.textHint,
                            fontSize: 11)),
                ],
              ),
              trailing: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(Formatters.currency(d.amount, symbol: sym),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: color)),
                  if (d.paidAmount > 0)
                    Text(
                      'سُدد: ${Formatters.currency(d.paidAmount, symbol: sym)}',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint),
                    ),
                ],
              ),
            ),
            if (!d.isSettled) ...[
              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: d.progressPercent,
                    backgroundColor: color.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 6,
                  ),
                ),
              ),
              // Actions
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => _showPaySheet(context, d),
                      icon: const Icon(Icons.payment_rounded, size: 16),
                      label: const Text('سداد جزئي'),
                      style: TextButton.styleFrom(foregroundColor: color),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () =>
                          context.read<FinanceProvider>().settleDebt(d.id!),
                      icon: const Icon(Icons.check_circle_rounded, size: 16),
                      label: const Text('تسوية كاملة'),
                      style: TextButton.styleFrom(
                          foregroundColor: AppColors.accent),
                    ),
                  ),
                ]),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle,
                          color: AppColors.accent, size: 16),
                      SizedBox(width: 6),
                      Text('تم التسوية ✅',
                          style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 12)),
                    ],
                  ),
                ),
              ),
          ]),
        );
      },
    );
  }

  void _showPaySheet(BuildContext ctx, Debt debt) {
    final ctrl = TextEditingController();
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    final settings = ctx.read<SettingsProvider>();
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text('سداد دين ${debt.personName}',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1E1B4B))),
              const SizedBox(height: 8),
              Text(
                'المتبقي: ${Formatters.currency(debt.remainingAmount, symbol: settings.currencySymbol)}',
                style: TextStyle(
                    color: isDark ? Colors.white60 : AppColors.textSecondary,
                    fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  hintText: 'مبلغ السداد',
                  suffixText: settings.currencySymbol,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    final amount = double.tryParse(ctrl.text.trim());
                    if (amount == null || amount <= 0) return;
                    ctx.read<FinanceProvider>().payDebt(debt.id!, amount);
                    Navigator.pop(c);
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary),
                  child: const Text('سداد',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Add Wallet Sheet ───────────────────────────────────────────────────────

class _AddWalletSheet extends StatefulWidget {
  final Wallet? existing;
  const _AddWalletSheet({this.existing});
  @override
  State<_AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<_AddWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  late String _selectedType;
  late String _selectedIcon;
  late String _selectedColor;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl.text = e?.name ?? '';
    _balanceCtrl.text = e != null ? e.balance.toStringAsFixed(0) : '';
    _selectedType = e?.type ?? 'wallet';
    _selectedIcon = e?.icon ?? '💰';
    _selectedColor = e?.color ?? '#7C3AED';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              widget.existing == null ? 'إضافة محفظة جديدة' : 'تعديل المحفظة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1E1B4B),
              ),
            ),
            const SizedBox(height: 16),
            // Type selector
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: Wallet.walletTypes.map((t) {
                  final sel = t['type'] == _selectedType;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedType = t['type']!;
                      _selectedIcon = t['icon']!;
                      _selectedColor = t['color']!;
                      if (_nameCtrl.text.isEmpty) {
                        _nameCtrl.text = t['name']!;
                      }
                    }),
                    child: Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : (isDark
                                ? AppColors.cardDark
                                : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(12),
                        border: sel
                            ? Border.all(color: AppColors.primary, width: 2)
                            : null,
                      ),
                      child: Row(children: [
                        Text(t['icon']!, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 6),
                        Text(t['name']!,
                            style: TextStyle(
                                fontWeight:
                                    sel ? FontWeight.w700 : FontWeight.w500,
                                color: sel
                                    ? AppColors.primary
                                    : (isDark
                                        ? Colors.white60
                                        : AppColors.textSecondary))),
                      ]),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم المحفظة',
                prefixIcon: Icon(Icons.label_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _balanceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'الرصيد الحالي',
                prefixIcon: Icon(Icons.account_balance_rounded),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C3AED),
                ),
                child: Text(
                  widget.existing == null ? 'إضافة' : 'حفظ التغييرات',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final balance = double.tryParse(_balanceCtrl.text.trim()) ?? 0;
    if (name.isEmpty) return;

    final finance = context.read<FinanceProvider>();
    final wallet = Wallet(
      id: widget.existing?.id,
      name: name,
      type: _selectedType,
      balance: balance,
      icon: _selectedIcon,
      color: _selectedColor,
    );

    if (widget.existing == null) {
      finance.addWallet(wallet);
    } else {
      finance.updateWallet(wallet);
    }
    Navigator.pop(context);
  }
}

// ─── Transfer Sheet ─────────────────────────────────────────────────────────

class _TransferSheet extends StatefulWidget {
  const _TransferSheet();
  @override
  State<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<_TransferSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int? _fromId;
  int? _toId;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final settings = context.watch<SettingsProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wallets = finance.activeWallets;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            Text('تحويل بين المحافظ',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1E1B4B))),
            const SizedBox(height: 16),
            // From
            DropdownButtonFormField<int>(
              initialValue: _fromId,
              decoration: const InputDecoration(
                labelText: 'من محفظة',
                prefixIcon: Icon(Icons.output_rounded),
              ),
              items: wallets
                  .map((w) => DropdownMenuItem(
                      value: w.id,
                      child: Text(
                          '${w.icon} ${w.name} (${Formatters.currency(w.balance, symbol: settings.currencySymbol)})')))
                  .toList(),
              onChanged: (v) => setState(() => _fromId = v),
            ),
            const SizedBox(height: 12),
            // To
            DropdownButtonFormField<int>(
              initialValue: _toId,
              decoration: const InputDecoration(
                labelText: 'إلى محفظة',
                prefixIcon: Icon(Icons.input_rounded),
              ),
              items: wallets
                  .where((w) => w.id != _fromId)
                  .map((w) => DropdownMenuItem(
                      value: w.id, child: Text('${w.icon} ${w.name}')))
                  .toList(),
              onChanged: (v) => setState(() => _toId = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'المبلغ',
                prefixIcon: const Icon(Icons.attach_money_rounded),
                suffixText: settings.currencySymbol,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة (اختياري)',
                prefixIcon: Icon(Icons.note_outlined),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  final amount = double.tryParse(_amountCtrl.text.trim());
                  if (amount == null ||
                      amount <= 0 ||
                      _fromId == null ||
                      _toId == null) {
                    return;
                  }
                  finance.transferBetweenWallets(
                    _fromId!,
                    _toId!,
                    amount,
                    note: _noteCtrl.text.trim().isNotEmpty
                        ? _noteCtrl.text.trim()
                        : null,
                  );
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.swap_horiz_rounded),
                label: const Text('تحويل',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Add Debt Sheet ─────────────────────────────────────────────────────────

class _AddDebtSheet extends StatefulWidget {
  final Debt? existing;
  const _AddDebtSheet({this.existing});
  @override
  State<_AddDebtSheet> createState() => _AddDebtSheetState();
}

class _AddDebtSheetState extends State<_AddDebtSheet> {
  final _nameCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _type = 'i_owe';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e.personName;
      _amountCtrl.text = e.amount.toStringAsFixed(0);
      _noteCtrl.text = e.note ?? '';
      _type = e.type;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              widget.existing == null ? 'تسجيل دين جديد' : 'تعديل الدين',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1E1B4B),
              ),
            ),
            const SizedBox(height: 16),
            // Type selector
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _type = 'i_owe'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _type == 'i_owe'
                          ? AppColors.errorLight.withValues(alpha: 0.12)
                          : (isDark
                              ? AppColors.cardDark
                              : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(12),
                      border: _type == 'i_owe'
                          ? Border.all(color: AppColors.errorLight, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text('دين عليّ',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _type == 'i_owe'
                                  ? AppColors.errorLight
                                  : AppColors.textHint)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _type = 'owed_to_me'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _type == 'owed_to_me'
                          ? AppColors.successLight.withValues(alpha: 0.12)
                          : (isDark
                              ? AppColors.cardDark
                              : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(12),
                      border: _type == 'owed_to_me'
                          ? Border.all(color: AppColors.successLight, width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text('دين لي',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _type == 'owed_to_me'
                                  ? AppColors.successLight
                                  : AppColors.textHint)),
                    ),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'اسم الشخص',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'المبلغ',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة (اختياري)',
                prefixIcon: Icon(Icons.note_outlined),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _type == 'i_owe'
                      ? AppColors.errorLight
                      : AppColors.successLight,
                ),
                child: Text(
                  widget.existing == null ? 'تسجيل الدين' : 'حفظ',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (name.isEmpty || amount == null || amount <= 0) return;

    final finance = context.read<FinanceProvider>();
    final debt = Debt(
      id: widget.existing?.id,
      personName: name,
      amount: amount,
      paidAmount: widget.existing?.paidAmount ?? 0,
      type: _type,
      note: _noteCtrl.text.trim().isNotEmpty ? _noteCtrl.text.trim() : null,
    );

    if (widget.existing == null) {
      finance.addDebt(debt);
    } else {
      finance.updateDebt(debt);
    }
    Navigator.pop(context);
  }
}
