import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';

class NoSpendChallengeScreen extends StatefulWidget {
  const NoSpendChallengeScreen({super.key});

  @override
  State<NoSpendChallengeScreen> createState() => _NoSpendChallengeScreenState();
}

class _NoSpendChallengeScreenState extends State<NoSpendChallengeScreen>
    with SingleTickerProviderStateMixin {
  int _currentStreak = 0;
  int _bestStreak = 0;
  int _targetDays = 7;
  bool _challengeActive = false;
  String _challengeStartDate = '';
  late AnimationController _animCtrl;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _scaleAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.elasticOut);
    _loadChallengeData();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChallengeData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bestStreak = prefs.getInt('challenge_best_streak') ?? 0;
      _targetDays = prefs.getInt('challenge_target_days') ?? 7;
      _challengeActive = prefs.getBool('challenge_active') ?? false;
      _challengeStartDate = prefs.getString('challenge_start_date') ?? '';
    });
    _calculateStreak();
  }

  void _calculateStreak() {
    final finance = context.read<FinanceProvider>();
    final now = DateTime.now();
    int streak = 0;

    for (int i = 0; i < 365; i++) {
      final day = now.subtract(Duration(days: i));
      final dayExpenses = finance.expenses
          .where((e) =>
              e.date.year == day.year &&
              e.date.month == day.month &&
              e.date.day == day.day)
          .toList();

      if (dayExpenses.isEmpty) {
        streak++;
      } else {
        break;
      }
    }

    setState(() {
      _currentStreak = streak;
      if (streak > _bestStreak) {
        _bestStreak = streak;
        _saveBestStreak();
      }
    });
  }

  Future<void> _saveBestStreak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('challenge_best_streak', _bestStreak);
  }

  Future<void> _startChallenge() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _challengeActive = true;
      _challengeStartDate = DateTime.now().toIso8601String();
    });
    await prefs.setBool('challenge_active', true);
    await prefs.setString('challenge_start_date', _challengeStartDate);
    await prefs.setInt('challenge_target_days', _targetDays);
  }

  Future<void> _endChallenge() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _challengeActive = false);
    await prefs.setBool('challenge_active', false);
  }

  int get _challengeDaysElapsed {
    if (_challengeStartDate.isEmpty) return 0;
    final start = DateTime.tryParse(_challengeStartDate);
    if (start == null) return 0;
    return DateTime.now().difference(start).inDays;
  }

  double get _challengeProgress {
    if (_targetDays == 0) return 0;
    return (_currentStreak / _targetDays).clamp(0.0, 1.0);
  }

  List<_Badge> get _earnedBadges {
    final badges = <_Badge>[];
    if (_bestStreak >= 1) {
      badges.add(const _Badge('🌱', 'البداية', 'يوم واحد بدون صرف'));
    }
    if (_bestStreak >= 3) {
      badges.add(const _Badge('🔥', 'مُلتزم', '3 أيام متتالية'));
    }
    if (_bestStreak >= 7) {
      badges.add(const _Badge('⭐', 'أسبوع كامل', '7 أيام بدون صرف'));
    }
    if (_bestStreak >= 14) {
      badges.add(const _Badge('🏆', 'بطل التوفير', '14 يوم بدون صرف'));
    }
    if (_bestStreak >= 30) {
      badges.add(const _Badge('💎', 'أسطوري', 'شهر كامل بدون صرف'));
    }
    return badges;
  }

  double get _estimatedSavings {
    final finance = context.read<FinanceProvider>();
    final avgDaily = finance.totalMonthlyIncome > 0
        ? finance.totalCurrentMonthExpenses / DateTime.now().day.clamp(1, 30)
        : 0.0;
    return avgDaily * _currentStreak;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final sym = settings.currencySymbol;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // ── Header ──
            SliverToBoxAdapter(child: _buildHeader(isDark)),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Streak Circle ──
                  ScaleTransition(
                    scale: _scaleAnim,
                    child: _StreakCircle(
                      streak: _currentStreak,
                      target: _targetDays,
                      progress: _challengeProgress,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Stats Row ──
                  Row(children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.whatshot_rounded,
                        label: 'الحالي',
                        value: '$_currentStreak يوم',
                        color: AppColors.errorLight,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.emoji_events_rounded,
                        label: 'الأفضل',
                        value: '$_bestStreak يوم',
                        color: AppColors.warningLight,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.savings_rounded,
                        label: 'وفرت تقريباً',
                        value: Formatters.currencyCompact(_estimatedSavings,
                            symbol: sym),
                        color: AppColors.accent,
                        isDark: isDark,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 24),

                  // ── Challenge Control ──
                  _ChallengeControl(
                    active: _challengeActive,
                    targetDays: _targetDays,
                    daysElapsed: _challengeDaysElapsed,
                    onStart: _startChallenge,
                    onEnd: _endChallenge,
                    onTargetChanged: (v) => setState(() => _targetDays = v),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),

                  // ── Badges ──
                  _BadgesSection(badges: _earnedBadges, isDark: isDark),
                  const SizedBox(height: 24),

                  // ── Tips ──
                  _TipsCard(isDark: isDark),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.accent,
            AppColors.accent.withValues(alpha: 0.7),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (Navigator.canPop(context))
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            const SizedBox(width: 12),
            const Text('تحدي عدم الصرف 🔥',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 8),
          const Text(
            'كم يوم تقدر تمضيه بدون ما تصرف؟ تحدى نفسك!',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ─── Streak Circle ──────────────────────────────────────────────────────────

class _StreakCircle extends StatelessWidget {
  final int streak;
  final int target;
  final double progress;
  final bool isDark;
  const _StreakCircle({
    required this.streak,
    required this.target,
    required this.progress,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 200,
        height: 200,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 200,
              height: 200,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 12,
                backgroundColor: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress >= 1.0 ? AppColors.warningLight : AppColors.accent,
                ),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$streak',
                  style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  ),
                ),
                Text(
                  'يوم متتالي',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white60 : AppColors.textHint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'الهدف: $target يوم',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white38 : AppColors.textHint,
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

// ─── Stat Card ──────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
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
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: isDark ? Colors.white : AppColors.textPrimary,
              )),
          Text(label,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white60 : AppColors.textHint,
              )),
        ],
      ),
    );
  }
}

// ─── Challenge Control ──────────────────────────────────────────────────────

class _ChallengeControl extends StatelessWidget {
  final bool active;
  final int targetDays;
  final int daysElapsed;
  final VoidCallback onStart;
  final VoidCallback onEnd;
  final ValueChanged<int> onTargetChanged;
  final bool isDark;
  const _ChallengeControl({
    required this.active,
    required this.targetDays,
    required this.daysElapsed,
    required this.onStart,
    required this.onEnd,
    required this.onTargetChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('⏱️  إعدادات التحدي',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isDark ? Colors.white : AppColors.textPrimary,
              )),
          const SizedBox(height: 16),
          Text('عدد الأيام المستهدفة:',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white60 : AppColors.textSecondary,
              )),
          const SizedBox(height: 8),
          Row(
            children: [3, 7, 14, 30].map((d) {
              final selected = targetDays == d;
              return Expanded(
                child: GestureDetector(
                  onTap: active ? null : () => onTargetChanged(d),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.accent
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.grey.withValues(alpha: 0.1)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$d يوم',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: selected
                            ? Colors.white
                            : (isDark
                                ? Colors.white60
                                : AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: active ? onEnd : onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    active ? AppColors.errorLight : AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  const SizedBox(width: 8),
                  Text(
                    active ? 'إنهاء التحدي' : 'ابدأ التحدي!',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          if (active) ...[
            const SizedBox(height: 12),
            Center(
              child: Text(
                'مضى $daysElapsed يوم من أصل $targetDays',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white60 : AppColors.textHint,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Badges Section ─────────────────────────────────────────────────────────

class _Badge {
  final String emoji;
  final String title;
  final String desc;
  const _Badge(this.emoji, this.title, this.desc);
}

class _BadgesSection extends StatelessWidget {
  final List<_Badge> badges;
  final bool isDark;
  const _BadgesSection({required this.badges, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🏅  الإنجازات',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isDark ? Colors.white : AppColors.textPrimary,
              )),
          const SizedBox(height: 16),
          if (badges.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'ابدأ التحدي لتحصل على إنجازاتك الأولى!',
                  style: TextStyle(
                    color: isDark ? Colors.white38 : AppColors.textHint,
                    fontSize: 14,
                  ),
                ),
              ),
            )
          else
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: badges
                  .map((b) => _BadgeChip(badge: b, isDark: isDark))
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final _Badge badge;
  final bool isDark;
  const _BadgeChip({required this.badge, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(badge.emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(badge.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isDark ? Colors.white : AppColors.textPrimary,
                  )),
              Text(badge.desc,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white60 : AppColors.textHint,
                  )),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Tips Card ──────────────────────────────────────────────────────────────

class _TipsCard extends StatelessWidget {
  final bool isDark;
  const _TipsCard({required this.isDark});

  static const _tips = [
    '💡 جهّز وجباتك من البيت بدل الطلب من بره',
    '💡 خل عندك يوم ثابت للتسوق بدل كل يوم',
    '💡 اشرب ماء بدل المشروبات الجاهزة',
    '💡 استخدم النقل العام بدل سيارتك',
    '💡 راجع اشتراكاتك الشهرية وألغي اللي ما تحتاجه',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('💡  نصائح للتوفير',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isDark ? Colors.white : AppColors.textPrimary,
              )),
          const SizedBox(height: 12),
          ..._tips.map(
            (t) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(t,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                    height: 1.6,
                  )),
            ),
          ),
        ],
      ),
    );
  }
}
