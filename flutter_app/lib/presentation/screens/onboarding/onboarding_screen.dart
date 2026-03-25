import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../core/theme/app_theme.dart';
import '../../../providers/settings_provider.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _controller = PageController();
  int _currentPage = 0;

  // Voice demo state
  bool _voiceDemoActive = false;
  String _voiceDemoResult = '';
  bool _voiceDemoSuccess = false;
  final stt.SpeechToText _speech = stt.SpeechToText();

  // Permission state
  bool _micPermGranted = false;
  bool _notifPermGranted = false;

  // Currency selection
  String _selectedCurrency = 'IQD';
  String _selectedSymbol = 'ع.د';

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  static const _totalPages = 7;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  void _next() {
    if (_currentPage < _totalPages - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
    if (mounted) {
      final settings = context.read<SettingsProvider>();
      settings.setCurrency(_selectedCurrency, _selectedSymbol);
    }
    widget.onComplete();
  }

  Future<void> _tryVoiceDemo() async {
    if (_voiceDemoActive) return;
    setState(() {
      _voiceDemoActive = true;
      _voiceDemoResult = 'جاري الاستماع...';
      _voiceDemoSuccess = false;
    });

    bool available = false;
    if (!kIsWeb) {
      available = await _speech.initialize(
        onError: (_) => setState(() {
          _voiceDemoActive = false;
          _voiceDemoResult = 'حاول مرة أخرى 🔄';
        }),
      );
    }

    if (available) {
      _speech.listen(
        onResult: (result) {
          setState(() {
            _voiceDemoResult = result.recognizedWords;
            if (result.finalResult) {
              _voiceDemoActive = false;
              _voiceDemoSuccess = true;
              _voiceDemoResult = '✅ ممتاز! قلت: "${result.recognizedWords}"';
              _micPermGranted = true;
            }
          });
        },
        localeId: 'ar',
        listenFor: const Duration(seconds: 5),
      );
    } else {
      setState(() {
        _voiceDemoActive = false;
        _voiceDemoResult = 'يرجى السماح بصلاحية الميكروفون أولاً';
      });
    }
  }

  Future<void> _requestMicPermission() async {
    if (kIsWeb) {
      setState(() => _micPermGranted = true);
      return;
    }
    final available = await _speech.initialize();
    setState(() => _micPermGranted = available);
  }

  void _requestNotifPermission() {
    // Notifications are handled at plugin level; just mark as granted for onboarding
    setState(() => _notifPermGranted = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseCtrl.dispose();
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            PageView(
              controller: _controller,
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: [
                _buildWelcomePage(),
                _buildFeaturePage(
                  icon: Icons.pie_chart_rounded,
                  gradient: const [Color(0xFF10B981), Color(0xFF22C55E)],
                  title: 'تتبع مصروفاتك 📊',
                  subtitle:
                      'سجل كل مصروفاتك وراقب أين يذهب مالك مع تصنيفات ذكية وتقارير مفصلة',
                  features: const [
                    '📝 تسجيل سريع بالصوت أو يدوياً',
                    '📂 9 تصنيفات ذكية',
                    '📈 تقارير بصرية تفاعلية',
                  ],
                ),
                _buildFeaturePage(
                  icon: Icons.savings_rounded,
                  gradient: const [Color(0xFFF59E0B), Color(0xFFD97706)],
                  title: 'حقق أهدافك 🎯',
                  subtitle:
                      'حدد أهداف ادخار وتابع تقدمك نحو تحقيقها مع تحديات ممتعة',
                  features: const [
                    '🏆 تحديات ادخار مع إنجازات',
                    '📊 متابعة التقدم للأهداف',
                    '💰 محافظ متعددة',
                  ],
                ),
                _buildVoiceDemoPage(),
                _buildPermissionsPage(),
                _buildCurrencyPage(),
                _buildReadyPage(),
              ],
            ),

            // Skip button
            Positioned(
              top: 56,
              left: 20,
              child: _currentPage < _totalPages - 1
                  ? TextButton(
                      onPressed: _finish,
                      child: const Text('تخطي',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                    )
                  : const SizedBox(),
            ),

            // Bottom controls
            Positioned(
              bottom: 50,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _totalPages,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: _currentPage == i ? 24 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color:
                              _currentPage == i ? Colors.white : Colors.white38,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _next,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text(
                          _currentPage < _totalPages - 1
                              ? 'التالي'
                              : 'ابدأ الآن! 🚀',
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Page 0: Welcome ─────────────────────────────────────────────────────

  Widget _buildWelcomePage() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      size: 65, color: Colors.white),
                ),
              ),
              const SizedBox(height: 40),
              const Text(
                'مرحباً بك في فلوسك! 👋',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'تطبيقك الذكي لإدارة أموالك الشخصية\nبسهولة واحترافية',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: Colors.white70, fontSize: 16, height: 1.6),
              ),
              const SizedBox(height: 32),
              // Feature chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _chip('📊 تقارير ذكية'),
                  _chip('🎤 مساعد صوتي'),
                  _chip('💰 محافظ متعددة'),
                  _chip('🏆 إنجازات'),
                  _chip('🌙 وضع ليلي'),
                ],
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Text(label,
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
    );
  }

  // ─── Generic Feature Page (pages 1, 2) ────────────────────────────────────

  Widget _buildFeaturePage({
    required IconData icon,
    required List<Color> gradient,
    required String title,
    required String subtitle,
    required List<String> features,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 55, color: Colors.white),
              ),
              const SizedBox(height: 36),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.3)),
              const SizedBox(height: 12),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 15, height: 1.6)),
              const SizedBox(height: 24),
              ...features.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(f,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  )),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Page 3: Interactive Voice Demo ───────────────────────────────────────

  Widget _buildVoiceDemoPage() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFEC4899)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              const Text('مساعد صوتي ذكي 🎤',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              const Text(
                  'جرب الآن! اضغط الزر وقل أي شيء\nمثل: "أضف مصروف عشرة آلاف"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white70, fontSize: 15, height: 1.6)),
              const SizedBox(height: 32),

              // Voice button
              GestureDetector(
                onTap: _tryVoiceDemo,
                child: ScaleTransition(
                  scale: _voiceDemoActive
                      ? _pulseAnim
                      : const AlwaysStoppedAnimation(1.0),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: _voiceDemoSuccess
                          ? Colors.green.withValues(alpha: 0.3)
                          : Colors.white
                              .withValues(alpha: _voiceDemoActive ? 0.3 : 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3), width: 3),
                    ),
                    child: Icon(
                      _voiceDemoSuccess
                          ? Icons.check_circle_rounded
                          : _voiceDemoActive
                              ? Icons.hearing_rounded
                              : Icons.mic_rounded,
                      size: 55,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Result
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Container(
                  key: ValueKey(_voiceDemoResult),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _voiceDemoResult.isEmpty
                        ? 'اضغط على الميكروفون للتجربة'
                        : _voiceDemoResult,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              // Demo commands
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  children: [
                    Text('💡 أمثلة على الأوامر الصوتية:',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text('"أضف مصروف 5000"\n"كم الرصيد؟"\n"عرض المصاريف"',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white60, fontSize: 13, height: 1.6)),
                  ],
                ),
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Page 4: Permissions ──────────────────────────────────────────────────

  Widget _buildPermissionsPage() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.security_rounded,
                    size: 55, color: Colors.white),
              ),
              const SizedBox(height: 30),
              const Text('الصلاحيات 🔐',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text('فلوسك يحتاج بعض الصلاحيات ليعمل بشكل كامل',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white70, fontSize: 14, height: 1.5)),
              const SizedBox(height: 28),

              // Mic permission
              _permissionTile(
                icon: Icons.mic_rounded,
                label: 'الميكروفون',
                desc: 'للمساعد الصوتي الذكي',
                granted: _micPermGranted,
                onTap: _requestMicPermission,
              ),
              const SizedBox(height: 12),

              // Notification permission
              _permissionTile(
                icon: Icons.notifications_rounded,
                label: 'الإشعارات',
                desc: 'للتنبيهات والتذكيرات',
                granted: _notifPermGranted,
                onTap: _requestNotifPermission,
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permissionTile({
    required IconData icon,
    required String label,
    required String desc,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: granted ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: granted ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: granted
                ? Colors.greenAccent.withValues(alpha: 0.5)
                : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700)),
                  Text(desc,
                      style:
                          const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            Icon(
              granted
                  ? Icons.check_circle_rounded
                  : Icons.arrow_forward_ios_rounded,
              color: granted ? Colors.greenAccent : Colors.white54,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Page 5: Currency Selection ───────────────────────────────────────────

  Widget _buildCurrencyPage() {
    final currencies = SettingsProvider.supportedCurrencies;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF9333EA)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 80),
              const Text('اختر عملتك 💱',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('يمكنك تغييرها لاحقاً من الإعدادات',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 140),
                  itemCount: currencies.length,
                  itemBuilder: (_, i) {
                    final c = currencies[i];
                    final selected = _selectedCurrency == c['code'];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _selectedCurrency = c['code']!;
                          _selectedSymbol = c['symbol']!;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.25)
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  selected ? Colors.white : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(c['symbol']!,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c['name']!,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700)),
                                    Text(c['code']!,
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                              if (selected)
                                const Icon(Icons.check_circle_rounded,
                                    color: Colors.white, size: 22),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Page 6: Ready ────────────────────────────────────────────────────────

  Widget _buildReadyPage() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF059669), Color(0xFF10B981)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.rocket_launch_rounded,
                      size: 65, color: Colors.white),
                ),
              ),
              const SizedBox(height: 36),
              const Text('كل شيء جاهز! 🎉',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 16),
              const Text(
                'أنت جاهز لإدارة أموالك بذكاء\nابدأ بإضافة مصادر دخلك ومصروفاتك',
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: Colors.white70, fontSize: 15, height: 1.6),
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    Text('💡 نصيحة سريعة',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    SizedBox(height: 8),
                    Text(
                      'اضغط على زر ✨ في المنتصف\nلاستخدام المساعد الصوتي في أي وقت!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white70, fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}
