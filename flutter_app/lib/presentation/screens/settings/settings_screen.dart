import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/finance_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/services/cloud_sync_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final finance = context.watch<FinanceProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
        body: CustomScrollView(
          slivers: [
            // ── Hero Header ──
            SliverToBoxAdapter(
              child: _ProfileHeader(
                finance: finance,
                settings: settings,
                sym: settings.currencySymbol,
              ),
            ),

            // ── Settings Content ──
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Appearance
                  _sectionLabel('المظهر'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: [
                      _ThemeModeTile(isDark: isDark, settings: settings),
                      const Divider(height: 0, indent: 16, endIndent: 16),
                      _SwitchTile(
                        icon: Icons.dark_mode_rounded,
                        iconColor: const Color(0xFF6366F1),
                        title: 'وضع ليلي تلقائي',
                        subtitle: 'تفعيل من 8 مساءً إلى 6 صباحاً',
                        value: settings.autoDarkMode,
                        onChanged: settings.setAutoDarkMode,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Theme Presets
                  _sectionLabel('السمة العراقية'),
                  const SizedBox(height: 8),
                  _ThemePresetsGrid(settings: settings, isDark: isDark),

                  const SizedBox(height: 20),

                  // Simplicity Mode
                  _sectionLabel('وضع البساطة'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: [
                      _SwitchTile(
                        icon: Icons.elderly_rounded,
                        iconColor: const Color(0xFF16A34A),
                        title: 'وضع البساطة',
                        subtitle: 'خطوط أكبر وأزرار واضحة لكبار السن',
                        value: settings.simplicityMode,
                        onChanged: settings.setSimplicityMode,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Achievements
                  _sectionLabel(
                      'الإنجازات (${settings.unlockedAchievements.length}/${settings.achievements.length})'),
                  const SizedBox(height: 8),
                  _AchievementsGrid(settings: settings, isDark: isDark),

                  const SizedBox(height: 20),

                  // Daily Spending Limit
                  _sectionLabel('حد الصرف اليومي'),
                  const SizedBox(height: 8),
                  _DailyLimitCard(
                    isDark: isDark,
                    settings: settings,
                    sym: settings.currencySymbol,
                  ),

                  const SizedBox(height: 20),

                  // Currency
                  _sectionLabel('العملة'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: SettingsProvider.supportedCurrencies
                        .asMap()
                        .entries
                        .map((e) {
                      final i = e.key;
                      final c = e.value;
                      final isSelected = settings.currency == c['code'];
                      final isLast =
                          i == SettingsProvider.supportedCurrencies.length - 1;
                      return Column(
                        children: [
                          ListTile(
                            onTap: () =>
                                settings.setCurrency(c['code']!, c['symbol']!),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 2),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.12)
                                    : Colors.grey.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  c['symbol']!,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textHint,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              c['name']!,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              c['code']!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.textHint),
                            ),
                            trailing: isSelected
                                ? Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.primary,
                                      size: 16,
                                    ),
                                  )
                                : null,
                          ),
                          if (!isLast)
                            const Divider(height: 0, indent: 16, endIndent: 16),
                        ],
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  // Notifications
                  _sectionLabel('الإشعارات'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: [
                      _SwitchTile(
                        icon: Icons.notifications_rounded,
                        iconColor: AppColors.warningLight,
                        title: 'تفعيل الإشعارات',
                        subtitle: 'تنبيهات الراتب والاستقطاعات والميزانية',
                        value: settings.notificationsEnabled,
                        onChanged: settings.setNotifications,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Financial Health Snapshot
                  _sectionLabel('اللقطة المالية'),
                  const SizedBox(height: 8),
                  _FinancialSnapshot(
                    finance: finance,
                    sym: settings.currencySymbol,
                    isDark: isDark,
                  ),

                  const SizedBox(height: 20),

                  // Data Export/Import (Backup)
                  _sectionLabel('النسخ الاحتياطي'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: [
                      _NavTile(
                        icon: Icons.upload_rounded,
                        iconColor: AppColors.accent,
                        title: 'تصدير البيانات (نسخة احتياطية)',
                        onTap: () =>
                            _exportDataAsJson(context, finance, settings),
                      ),
                      const Divider(height: 0, indent: 16, endIndent: 16),
                      _NavTile(
                        icon: Icons.download_rounded,
                        iconColor: AppColors.primary,
                        title: 'استيراد البيانات (استرجاع)',
                        onTap: () => _importDataFromJson(context, finance),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Cloud Sync
                  _sectionLabel('المزامنة السحابية ☁️'),
                  const SizedBox(height: 8),
                  _CloudSyncSection(
                    isDark: isDark,
                    settings: settings,
                    finance: finance,
                  ),

                  const SizedBox(height: 20),

                  // About
                  _sectionLabel('حول التطبيق'),
                  const SizedBox(height: 8),
                  _SettingsCard(
                    isDark: isDark,
                    children: [
                      _NavTile(
                        icon: Icons.info_outline_rounded,
                        iconColor: AppColors.info,
                        title: 'إصدار التطبيق',
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'v1.0.0',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        onTap: () {},
                      ),
                      const Divider(height: 0, indent: 16, endIndent: 16),
                      _NavTile(
                        icon: Icons.privacy_tip_outlined,
                        iconColor: AppColors.accent,
                        title: 'سياسة الخصوصية',
                        onTap: () {},
                      ),
                      const Divider(height: 0, indent: 16, endIndent: 16),
                      _NavTile(
                        icon: Icons.star_rounded,
                        iconColor: AppColors.warningLight,
                        title: 'قيّم التطبيق',
                        onTap: () {},
                      ),
                      const Divider(height: 0, indent: 16, endIndent: 16),
                      _NavTile(
                        icon: Icons.help_outline_rounded,
                        iconColor: AppColors.primary,
                        title: 'المساعدة والدعم',
                        onTap: () {},
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // App Credit
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: AppColors.heroGradient),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'فلوسك',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'نظام إدارة الميزانية الشخصية',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'صُنع بـ ♥ لإدارة مالية أفضل',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Profile Header ────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final FinanceProvider finance;
  final SettingsProvider settings;
  final String sym;
  const _ProfileHeader({
    required this.finance,
    required this.settings,
    required this.sym,
  });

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
              const Spacer(),
              const Icon(Icons.settings_rounded,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              const Text(
                'الإعدادات',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (Navigator.canPop(context)) const SizedBox(width: 36),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient:
                  const LinearGradient(colors: AppColors.assistantGradient),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'المستخدم',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            settings.currencySymbol,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _MiniStat(
                label: 'الدخل',
                value: Formatters.currency(finance.totalMonthlyIncome,
                    symbol: sym),
                color: AppColors.successLight,
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.2),
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),
              _MiniStat(
                label: 'المصروفات',
                value: Formatters.currency(finance.totalCurrentMonthExpenses,
                    symbol: sym),
                color: AppColors.errorLight,
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.2),
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),
              _MiniStat(
                label: 'المتبقي',
                value:
                    Formatters.currency(finance.remainingBalance, symbol: sym),
                color: finance.remainingBalance >= 0
                    ? AppColors.accent
                    : AppColors.errorLight,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Data Export Helper ────────────────────────────────────────────────────────

void _exportDataAsJson(
    BuildContext context, FinanceProvider finance, SettingsProvider settings) {
  final data = {
    'exportDate': DateTime.now().toIso8601String(),
    'currency': settings.currency,
    'incomeSources': finance.incomeSources
        .map((s) => {'name': s.name, 'amount': s.amount})
        .toList(),
    'deductions': finance.deductions
        .map((d) => {
              'name': d.name,
              'amount': d.amount,
              'amountType': d.amountType,
              'category': d.category,
            })
        .toList(),
    'expenses': finance.currentMonthExpenses
        .map((e) => {
              'category': e.category,
              'amount': e.amount,
              'date': e.date.toIso8601String(),
              'note': e.note,
            })
        .toList(),
    'budgets': finance.budgets
        .map((b) => {'category': b.category, 'limit': b.amount})
        .toList(),
    'goals': finance.goals
        .map((g) => {
              'name': g.name,
              'targetAmount': g.targetAmount,
              'savedAmount': g.savedAmount,
            })
        .toList(),
    'summary': {
      'totalIncome': finance.totalMonthlyIncome,
      'totalDeductions': finance.totalMonthlyDeductions,
      'netIncome': finance.netIncome,
      'totalExpenses': finance.totalCurrentMonthExpenses,
      'remaining': finance.remainingBalance,
    },
  };

  final jsonStr = const JsonEncoder.withIndent('  ').convert(data);

  showDialog(
    context: context,
    builder: (ctx) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.download_done_rounded, color: AppColors.accent),
              SizedBox(width: 8),
              Text('بيانات مُصدَّرة',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: SelectableText(
              jsonStr,
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 11, height: 1.4),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      );
    },
  );
}

// ── Data Import Helper ────────────────────────────────────────────────────────

void _importDataFromJson(BuildContext context, FinanceProvider finance) {
  final ctrl = TextEditingController();
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showDialog(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.upload_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text('استيراد البيانات',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الصق بيانات JSON المُصدَّرة مسبقاً:',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : AppColors.textHint,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TextField(
                  controller: ctrl,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 11, height: 1.4),
                  decoration: InputDecoration(
                    hintText: '{ "exportDate": "...", ... }',
                    hintStyle: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white30 : Colors.grey.shade400,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              try {
                final data = jsonDecode(text) as Map<String, dynamic>;
                await DatabaseHelper.instance.importAllData(data);
                await finance.loadData();
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('✅ تم استيراد البيانات بنجاح!'),
                      backgroundColor: AppColors.accent,
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text('❌ خطأ في البيانات: $e'),
                      backgroundColor: AppColors.errorLight,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.download_rounded),
            label: const Text('استيراد'),
          ),
        ],
      ),
    ),
  );
}

// ── Financial Health Snapshot ──────────────────────────────────────────────────

class _FinancialSnapshot extends StatelessWidget {
  final FinanceProvider finance;
  final String sym;
  final bool isDark;
  const _FinancialSnapshot({
    required this.finance,
    required this.sym,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final income = finance.totalMonthlyIncome;
    final expenses = finance.totalCurrentMonthExpenses;
    final deductions = finance.totalMonthlyDeductions;
    final net = finance.netIncome;
    final remaining = finance.remainingBalance;

    // Savings ratio
    final savingsRatio = income > 0 ? ((remaining / income) * 100) : 0.0;

    // Score: 0-100
    int score = 50;
    if (savingsRatio >= 20) {
      score += 30;
    } else if (savingsRatio >= 10) {
      score += 15;
    } else if (savingsRatio < 0) {
      score -= 20;
    }

    // Budget adherence
    final budgets = finance.budgets;
    int overBudgetCount = 0;
    for (final b in budgets) {
      final spent = finance.expensesByCategory[b.category] ?? 0.0;
      if (spent > b.amount) overBudgetCount++;
    }
    if (budgets.isNotEmpty && overBudgetCount == 0) {
      score += 20;
    } else if (overBudgetCount > 0) {
      score -= (overBudgetCount * 5).clamp(0, 20);
    }

    score = score.clamp(0, 100);

    final Color scoreColor;
    final String scoreLabel;
    final IconData scoreIcon;
    if (score >= 75) {
      scoreColor = AppColors.success;
      scoreLabel = 'ممتاز';
      scoreIcon = Icons.emoji_events_rounded;
    } else if (score >= 50) {
      scoreColor = AppColors.warningLight;
      scoreLabel = 'جيد';
      scoreIcon = Icons.thumb_up_rounded;
    } else {
      scoreColor = AppColors.errorLight;
      scoreLabel = 'يحتاج تحسين';
      scoreIcon = Icons.warning_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Score row
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$score',
                    style: TextStyle(
                      color: scoreColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(scoreIcon, color: scoreColor, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'الصحة المالية: $scoreLabel',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scoreColor,
                          fontSize: 14,
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: score / 100,
                        backgroundColor: Colors.grey.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          // Stats grid
          Row(
            children: [
              Expanded(
                child: _SnapStat(
                  label: 'نسبة الادخار',
                  value: '${savingsRatio.toStringAsFixed(1)}%',
                  color: savingsRatio >= 20
                      ? AppColors.success
                      : savingsRatio >= 0
                          ? AppColors.warningLight
                          : AppColors.errorLight,
                ),
              ),
              Expanded(
                child: _SnapStat(
                  label: 'الإنفاق / الدخل',
                  value: income > 0
                      ? '${((expenses / income) * 100).toStringAsFixed(0)}%'
                      : '—',
                  color: income > 0 && (expenses / income) < 0.7
                      ? AppColors.success
                      : AppColors.warningLight,
                ),
              ),
              Expanded(
                child: _SnapStat(
                  label: 'ميزانيات متجاوزة',
                  value: '$overBudgetCount / ${budgets.length}',
                  color: overBudgetCount == 0
                      ? AppColors.success
                      : AppColors.errorLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SnapStat(
                  label: 'صافي الراتب',
                  value: Formatters.currency(net, symbol: sym),
                  color: AppColors.primary,
                ),
              ),
              Expanded(
                child: _SnapStat(
                  label: 'الاستقطاعات',
                  value: Formatters.currency(deductions, symbol: sym),
                  color: AppColors.warningLight,
                ),
              ),
              Expanded(
                child: _SnapStat(
                  label: 'المتبقي',
                  value: Formatters.currency(remaining, symbol: sym),
                  color:
                      remaining >= 0 ? AppColors.accent : AppColors.errorLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SnapStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SnapStat(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Mini Stat (Header) ────────────────────────────────────────────────────────

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

Widget _sectionLabel(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 0, right: 4),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.primary,
        fontWeight: FontWeight.w700,
        fontSize: 13,
        letterSpacing: 0.5,
      ),
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  final bool isDark;
  const _SettingsCard({required this.children, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(children: children),
      ),
    );
  }
}

class _ThemeModeTile extends StatelessWidget {
  final bool isDark;
  final SettingsProvider settings;
  const _ThemeModeTile({required this.isDark, required this.settings});

  @override
  Widget build(BuildContext context) {
    final current = settings.themeMode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(
                  current == ThemeMode.dark
                      ? Icons.dark_mode_rounded
                      : current == ThemeMode.system
                          ? Icons.brightness_auto_rounded
                          : Icons.light_mode_rounded,
                  color: const Color(0xFF6366F1),
                  size: 20)),
          const SizedBox(width: 12),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('مظهر التطبيق', style: TextStyle(fontWeight: FontWeight.w600)),
            Text('اختر الوضع المناسب لك',
                style: TextStyle(fontSize: 12, color: AppColors.textHint)),
          ]),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          _ThemeOption(
              label: 'فاتح',
              icon: Icons.light_mode_rounded,
              color: const Color(0xFFF59E0B),
              selected: current == ThemeMode.light,
              onTap: () => settings.setThemeMode(ThemeMode.light)),
          const SizedBox(width: 8),
          _ThemeOption(
              label: 'داكن',
              icon: Icons.dark_mode_rounded,
              color: const Color(0xFF6366F1),
              selected: current == ThemeMode.dark,
              onTap: () => settings.setThemeMode(ThemeMode.dark)),
          const SizedBox(width: 8),
          _ThemeOption(
              label: 'تلقائي',
              icon: Icons.brightness_auto_rounded,
              color: AppColors.accent,
              selected: current == ThemeMode.system,
              onTap: () => settings.setThemeMode(ThemeMode.system)),
        ]),
      ]),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeOption(
      {required this.label,
      required this.icon,
      required this.color,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.12)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.grey.withValues(alpha: 0.06)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected
                    ? color.withValues(alpha: 0.5)
                    : Colors.transparent,
                width: 2),
          ),
          child: Column(children: [
            Icon(icon, color: selected ? color : AppColors.textHint, size: 22),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? color : AppColors.textHint)),
          ]),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final void Function(bool) onChanged;

  const _SwitchTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      secondary: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
      value: value,
      activeThumbColor: AppColors.primary,
      onChanged: onChanged,
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget? trailing;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: trailing ??
          const Icon(Icons.chevron_left_rounded, color: AppColors.textHint),
    );
  }
}

// ─── Daily Limit Card ────────────────────────────────────────────────────────

class _DailyLimitCard extends StatelessWidget {
  final bool isDark;
  final SettingsProvider settings;
  final String sym;
  const _DailyLimitCard({
    required this.isDark,
    required this.settings,
    required this.sym,
  });

  @override
  Widget build(BuildContext context) {
    final current = settings.dailySpendingLimit;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.errorLight.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.speed_rounded,
                  color: AppColors.errorLight, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current > 0
                        ? 'الحد: ${current.toStringAsFixed(0)} $sym / يوم'
                        : 'غير محدد',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: isDark ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'سيظهر تنبيه عند تجاوز الحد',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _showLimitDialog(context, settings),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'تعديل',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  void _showLimitDialog(BuildContext context, SettingsProvider settings) {
    final ctrl = TextEditingController(
      text: settings.dailySpendingLimit > 0
          ? settings.dailySpendingLimit.toStringAsFixed(0)
          : '',
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('حد الصرف اليومي',
              style: TextStyle(fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'مثال: 50000',
                  suffixText: sym,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 8),
              Text('ضع 0 لإلغاء الحد',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : AppColors.textHint,
                  )),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final val = double.tryParse(ctrl.text) ?? 0;
                settings.setDailySpendingLimit(val);
                Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Theme Presets Grid ──────────────────────────────────────────────────────

class _ThemePresetsGrid extends StatelessWidget {
  final SettingsProvider settings;
  final bool isDark;
  const _ThemePresetsGrid({required this.settings, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final presets = SettingsProvider.themePresets;
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: presets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final p = presets[index];
          final id = p['id']!;
          final isSelected = settings.themePreset == id;
          final colors = AppTheme.getPreset(id);

          return GestureDetector(
            onTap: () => settings.setThemePreset(id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 80,
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? colors.primary : Colors.transparent,
                  width: 2.5,
                ),
                boxShadow: [
                  if (isSelected)
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: colors.heroGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(p['icon']!,
                          style: const TextStyle(fontSize: 18)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p['name']!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? colors.primary
                          : (isDark ? Colors.white70 : AppColors.textSecondary),
                    ),
                  ),
                  if (isSelected)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Achievements Grid ───────────────────────────────────────────────────────

class _AchievementsGrid extends StatelessWidget {
  final SettingsProvider settings;
  final bool isDark;
  const _AchievementsGrid({required this.settings, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final achievements = settings.achievements;
    if (achievements.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(
            'لا توجد إنجازات بعد',
            style:
                TextStyle(color: isDark ? Colors.white54 : AppColors.textHint),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: achievements.map((a) {
          final unlocked = a.isUnlocked;
          return Tooltip(
            message: '${a.title}\n${a.description}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: unlocked
                    ? AppColors.accent.withValues(alpha: 0.1)
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: unlocked
                      ? AppColors.accent.withValues(alpha: 0.4)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    a.icon,
                    style: TextStyle(
                      fontSize: 24,
                      color: unlocked ? null : Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    a.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: unlocked
                          ? (isDark ? Colors.white : AppColors.textPrimary)
                          : (isDark ? Colors.white38 : Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 44,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: a.progress,
                        minHeight: 3,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.grey.shade300,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          unlocked ? AppColors.accent : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Cloud Sync Section ────────────────────────────────────────────────────────

class _CloudSyncSection extends StatefulWidget {
  final bool isDark;
  final SettingsProvider settings;
  final FinanceProvider finance;
  const _CloudSyncSection({
    required this.isDark,
    required this.settings,
    required this.finance,
  });

  @override
  State<_CloudSyncSection> createState() => _CloudSyncSectionState();
}

class _CloudSyncSectionState extends State<_CloudSyncSection> {
  bool _syncing = false;
  String? _syncMessage;

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final isLoggedIn = s.syncToken.isNotEmpty;

    return _SettingsCard(
      isDark: widget.isDark,
      children: [
        // Enable/disable toggle
        _SwitchTile(
          icon: Icons.cloud_sync_rounded,
          iconColor: const Color(0xFF0EA5E9),
          title: 'المزامنة السحابية',
          subtitle:
              isLoggedIn ? 'مسجل: ${s.syncEmail}' : 'مزامنة بياناتك مع السيرفر',
          value: s.cloudSyncEnabled,
          onChanged: (v) => s.setCloudSyncEnabled(v),
        ),

        if (s.cloudSyncEnabled) ...[
          const Divider(height: 0, indent: 16, endIndent: 16),

          // Server URL
          _NavTile(
            icon: Icons.dns_rounded,
            iconColor: const Color(0xFF8B5CF6),
            title: s.syncServerUrl.isEmpty
                ? 'تعيين عنوان السيرفر'
                : s.syncServerUrl,
            onTap: () => _showServerUrlDialog(),
          ),

          if (s.syncServerUrl.isNotEmpty) ...[
            const Divider(height: 0, indent: 16, endIndent: 16),

            // Login / Logout
            if (!isLoggedIn)
              _NavTile(
                icon: Icons.login_rounded,
                iconColor: AppColors.accent,
                title: 'تسجيل الدخول',
                onTap: () => _showLoginDialog(),
              )
            else ...[
              _NavTile(
                icon: Icons.sync_rounded,
                iconColor: AppColors.primary,
                title: _syncing ? 'جاري المزامنة...' : 'مزامنة الآن',
                trailing: _syncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                onTap: _syncing ? () {} : () => _doSync(),
              ),
              const Divider(height: 0, indent: 16, endIndent: 16),
              if (s.lastSyncDate != null)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'آخر مزامنة: ${_formatDate(s.lastSyncDate!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              if (_syncMessage != null)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Text(
                    _syncMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: _syncMessage!.contains('❌')
                          ? AppColors.errorLight
                          : AppColors.accent,
                    ),
                  ),
                ),
              const Divider(height: 0, indent: 16, endIndent: 16),
              _NavTile(
                icon: Icons.logout_rounded,
                iconColor: AppColors.errorLight,
                title: 'تسجيل الخروج',
                onTap: () => _logout(),
              ),
            ],
          ],
        ],
      ],
    );
  }

  String _formatDate(DateTime d) {
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  void _showServerUrlDialog() {
    final ctrl = TextEditingController(text: widget.settings.syncServerUrl);
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('عنوان السيرفر'),
          content: TextField(
            controller: ctrl,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              hintText: 'http://192.168.1.100:3000',
              hintTextDirection: TextDirection.ltr,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final url = ctrl.text.trim();
                if (url.isNotEmpty) {
                  widget.settings.setSyncCredentials(
                    serverUrl: url,
                    token: widget.settings.syncToken,
                    email: widget.settings.syncEmail,
                  );
                }
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLoginDialog() {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    bool isRegister = false;
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: Text(isRegister ? 'إنشاء حساب' : 'تسجيل الدخول'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isRegister)
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: 'الاسم',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  if (isRegister) const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    textDirection: TextDirection.ltr,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        setDialogState(() => isRegister = !isRegister),
                    child: Text(
                      isRegister
                          ? 'لديك حساب؟ سجل دخول'
                          : 'ليس لديك حساب؟ أنشئ واحد',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: loading
                    ? null
                    : () async {
                        setDialogState(() => loading = true);
                        try {
                          final sync = CloudSyncService.instance;
                          final url = widget.settings.syncServerUrl;
                          Map<String, dynamic> result;
                          if (isRegister) {
                            result = await sync.register(
                              url,
                              nameCtrl.text.trim(),
                              emailCtrl.text.trim(),
                              passCtrl.text,
                            );
                          } else {
                            result = await sync.login(
                              url,
                              emailCtrl.text.trim(),
                              passCtrl.text,
                            );
                          }
                          final token = result['access_token'] as String? ??
                              result['token'] as String? ??
                              '';
                          if (token.isNotEmpty) {
                            widget.settings.setSyncCredentials(
                              serverUrl: url,
                              token: token,
                              email: emailCtrl.text.trim(),
                            );
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text('✅ تم تسجيل الدخول بنجاح!'),
                                  backgroundColor: AppColors.accent,
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          setDialogState(() => loading = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text('❌ $e'),
                                backgroundColor: AppColors.errorLight,
                              ),
                            );
                          }
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(isRegister ? 'إنشاء' : 'دخول'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _doSync() async {
    setState(() {
      _syncing = true;
      _syncMessage = null;
    });
    try {
      final s = widget.settings;
      final msg = await CloudSyncService.instance.fullSync(
        s.syncServerUrl,
        s.syncToken,
        s.lastSyncDate,
      );
      await s.updateLastSyncDate();
      await widget.finance.loadData();
      if (mounted) {
        setState(() {
          _syncing = false;
          _syncMessage = '✅ $msg';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _syncing = false;
          _syncMessage = '❌ $e';
        });
      }
    }
  }

  void _logout() {
    widget.settings.clearSyncData();
    setState(() => _syncMessage = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تسجيل الخروج'),
        backgroundColor: AppColors.info,
      ),
    );
  }
}
