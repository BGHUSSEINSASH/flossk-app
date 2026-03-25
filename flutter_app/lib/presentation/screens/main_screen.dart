import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import 'home/home_screen.dart';
import 'income/income_screen.dart';
import 'deductions/deductions_screen.dart';
import 'reports/reports_screen.dart';
import 'goals/goals_screen.dart';
import 'calendar/calendar_screen.dart';
import 'recurring/recurring_expenses_screen.dart';
import 'challenge/no_spend_challenge_screen.dart';
import 'wallet/wallet_screen.dart';
import 'search/search_screen.dart';
import 'transactions/transaction_history_screen.dart';
import '../widgets/voice_assistant_sheet.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  static const List<_NavItem> _items = [
    _NavItem(Icons.dashboard_rounded, Icons.dashboard_outlined, 'الرئيسية'),
    _NavItem(Icons.savings_rounded, Icons.savings_outlined, 'الدخل'),
    _NavItem(Icons.flag_rounded, Icons.flag_outlined, 'الأهداف'),
    _NavItem(Icons.account_balance_rounded, Icons.account_balance_outlined,
        'الخصومات'),
    _NavItem(Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'الإحصائيات'),
  ];

  final List<Widget> _screens = const [
    HomeScreen(),
    IncomeScreen(),
    GoalsScreen(),
    DeductionsScreen(),
    ReportsScreen(),
  ];

  void _onTap(int i) {
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = i);
  }

  void _openAssistant() {
    // FAB tap opens the AI voice assistant sheet
    _openAssistantSheet();
  }

  void _openAssistantSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceAssistantSheet(onNavigate: _onTap),
    );
  }

  void _openCalendar() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CalendarScreen()),
    );
  }

  void _openRecurring() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RecurringExpensesScreen()),
    );
  }

  void _openChallenge() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NoSpendChallengeScreen()),
    );
  }

  void _openWallet() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WalletScreen()),
    );
  }

  void _openSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SearchScreen()),
    );
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TransactionHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        extendBody: true,
        drawer: _AppDrawer(
          isDark: isDark,
          onCalendar: _openCalendar,
          onRecurring: _openRecurring,
          onChallenge: _openChallenge,
          onWallet: _openWallet,
          onSearch: _openSearch,
          onHistory: _openHistory,
        ),
        body: IndexedStack(index: _currentIndex, children: _screens),
        floatingActionButton: _AssistantFab(
            onTap: _openAssistant, onLongPress: _openAssistantSheet),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: _ProNavBar(
          currentIndex: _currentIndex,
          items: _items,
          onTap: _onTap,
          isDark: isDark,
        ),
      ),
    );
  }
}

class _AssistantFab extends StatefulWidget {
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  const _AssistantFab({required this.onTap, required this.onLongPress});
  @override
  State<_AssistantFab> createState() => _AssistantFabState();
}

class _AssistantFabState extends State<_AssistantFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.07).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppColors.assistantGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded,
              color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData icon;
  final String label;
  const _NavItem(this.activeIcon, this.icon, this.label);
}

// ─── App Drawer ────────────────────────────────────────────────────────────

class _AppDrawer extends StatelessWidget {
  final bool isDark;
  final VoidCallback onCalendar;
  final VoidCallback onRecurring;
  final VoidCallback onChallenge;
  final VoidCallback onWallet;
  final VoidCallback onSearch;
  final VoidCallback onHistory;

  const _AppDrawer({
    required this.isDark,
    required this.onCalendar,
    required this.onRecurring,
    required this.onChallenge,
    required this.onWallet,
    required this.onSearch,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF);
    final surface = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E1B4B);

    return Drawer(
      backgroundColor: bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(height: 12),
                  const Text('فلوسك',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const Text('إدارة مالية ذكية',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('المزيد',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white38 : Colors.grey.shade500)),
            ),
            const SizedBox(height: 8),
            _DrawerItem(
              icon: Icons.search_rounded,
              label: 'البحث الشامل',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onSearch();
              },
            ),
            const SizedBox(height: 4),
            _DrawerItem(
              icon: Icons.account_balance_wallet_rounded,
              label: 'المحافظ والديون',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onWallet();
              },
            ),
            const SizedBox(height: 4),
            _DrawerItem(
              icon: Icons.calendar_month_rounded,
              label: 'التقويم المالي',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onCalendar();
              },
            ),
            const SizedBox(height: 4),
            _DrawerItem(
              icon: Icons.repeat_rounded,
              label: 'المصروفات المتكررة',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onRecurring();
              },
            ),
            const SizedBox(height: 4),
            _DrawerItem(
              icon: Icons.local_fire_department_rounded,
              label: 'تحدي عدم الصرف',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onChallenge();
              },
            ),
            const SizedBox(height: 4),
            _DrawerItem(
              icon: Icons.receipt_long_rounded,
              label: 'سجل المعاملات',
              surface: surface,
              textColor: textColor,
              onTap: () {
                Navigator.pop(context);
                onHistory();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color surface;
  final Color textColor;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.surface,
    required this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 14),
                Text(label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textColor)),
                const Spacer(),
                Icon(Icons.chevron_left_rounded,
                    color: textColor.withValues(alpha: 0.4), size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final void Function(int) onTap;
  final bool isDark;

  const _ProNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.surfaceDark : Colors.white;
    return Container(
      decoration: BoxDecoration(
        color: bg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              _buildItem(context, 0),
              _buildItem(context, 1),
              const SizedBox(width: 68),
              _buildItem(context, 3),
              _buildItem(context, 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, int i) {
    final selected = currentIndex == i;
    final item = items[i];
    const active = AppColors.primary;
    final inactive = isDark ? Colors.white38 : Colors.grey.shade400;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(i),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? active.withValues(alpha: 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(selected ? item.activeIcon : item.icon,
                  color: selected ? active : inactive, size: 22),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? active : inactive,
              ),
              child: Text(item.label,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
