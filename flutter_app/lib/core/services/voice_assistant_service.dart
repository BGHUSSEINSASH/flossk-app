import 'dart:math';
import '../../data/models/savings_goal.dart';
import '../../data/models/wallet.dart';
import '../../providers/finance_provider.dart';
import '../../providers/settings_provider.dart';
import 'voice_input_service.dart';

/// Represents a message in the assistant conversation history.
class AssistantMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  const AssistantMessage(
      {required this.text, required this.isUser, required this.time});
}

/// Action that the assistant wants to perform after processing a command.
enum AssistantActionType {
  none,
  navigate,
  addExpense,
  addIncome,
  addDeduction,
  deleteExpense,
  deleteIncome,
  deleteDeduction,
  depositToGoal,
  withdrawFromGoal,
  addGoal,
  deleteGoal,
  addToWallet,
  withdrawFromWallet,
  transferWallet,
  addDebt,
  payDebt,
  settleDebt,
  addBudget,
  deleteBudget,
  walletBalance,
  addRecurring,
  exportData,
}

class AssistantAction {
  final AssistantActionType type;

  /// For navigate: tab index. For addExpense: {amount, category, title}
  final Map<String, dynamic> data;
  const AssistantAction({required this.type, this.data = const {}});
  static const AssistantAction none =
      AssistantAction(type: AssistantActionType.none);
}

class AssistantResponse {
  final String message;
  final AssistantAction action;
  const AssistantResponse(
      {required this.message, this.action = AssistantAction.none});
}

/// Conversation state for multi-turn interactions.
enum _ConvState {
  idle,
  awaitingAmount,
  awaitingCategory,
  awaitingName,
  awaitingConfirmation
}

/// Singleton smart Arabic voice command processor with multi-turn conversation.
class VoiceAssistantService {
  static final VoiceAssistantService _i = VoiceAssistantService._();
  factory VoiceAssistantService() => _i;
  VoiceAssistantService._();

  final VoiceInputService _voice = VoiceInputService();
  final _random = Random();

  // ── Conversation state for multi-turn interactions ──
  _ConvState _convState = _ConvState.idle;
  final Map<String, dynamic> _pendingData = {};
  AssistantActionType _pendingActionType = AssistantActionType.addExpense;

  bool get isListening => _voice.isListening;

  Future<bool> initialize() => _voice.initialize();
  Future<void> stopListening() => _voice.stopListening();

  Future<void> startListening({
    required void Function(String partial) onPartial,
    required void Function(String final_) onFinal,
  }) async {
    await _voice.startListening(
      onResult: onPartial,
      onFinal: onFinal,
      localeId: 'ar-SA',
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Arabic Text Normalization (critical for speech recognition accuracy)
  // ──────────────────────────────────────────────────────────────────────────

  /// Normalizes Arabic text to handle common speech-to-text variations.
  /// This is the single biggest accuracy improvement — Arabic STT engines
  /// produce inconsistent hamza/alef/taa forms and often insert diacritics.
  static String _normalize(String text) {
    var s = text.trim().toLowerCase();
    // Remove Arabic diacritics (tashkeel)
    s = s.replaceAll(
        RegExp(
            r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED]'),
        '');
    // Normalize alef variants → ا
    s = s.replaceAll(RegExp(r'[إأآٱءٲٳ]'), 'ا');
    // Normalize taa marbouta → ه
    s = s.replaceAll('ة', 'ه');
    // Normalize alef maqsura → ى → ي
    s = s.replaceAll('ى', 'ي');
    // Remove tatweel
    s = s.replaceAll('\u0640', '');

    // ── Dialect normalization ─────────────────────────────────────────
    // Maps dialect words to MSA equivalents, multiplying coverage by 5-7x
    // across Iraqi, Egyptian, Gulf, Levantine, Yemeni, and Maghrebi Arabic.
    const dialectMap = <String, String>{
      // Iraqi Arabic → MSA
      'شلون': 'كيف', 'شلونك': 'كيف حالك', 'شكو': 'ماذا',
      'شنو': 'ماذا', 'شني': 'ماذا', 'منو': 'من',
      'هسه': 'الان', 'هسا': 'الان', 'هسع': 'الان',
      'اكو': 'يوجد', 'ماكو': 'لا يوجد',
      'خوش': 'جيد', 'زين': 'حسنا', 'باشا': 'حسنا',
      'شخبارك': 'كيف حالك', 'شبيك': 'ما بك',
      'اشكد': 'كم', 'چم': 'كم', 'گم': 'كم',
      'شتريد': 'ماذا تريد', 'شتسوي': 'ماذا تفعل',
      'يمعود': '', 'يخويه': '', 'يابه': '',
      'اريده': 'اريد', 'اريدك': 'اريد',
      // Egyptian Arabic → MSA
      'عايز': 'اريد', 'عاوز': 'اريد', 'عايزه': 'اريد',
      'ازاي': 'كيف', 'ازي': 'كيف', 'دلوقتي': 'الان',
      'فين': 'اين', 'ليه': 'لماذا', 'كده': 'هكذا',
      'كتير': 'كثير', 'شويه': 'قليل', 'اوي': 'جدا',
      'ده': 'هذا', 'دي': 'هذه', 'دول': 'هؤلاء',
      'بتاع': 'خاص', 'بتاعي': 'خاصي', 'بتاعتي': 'خاصتي',
      'طب': '', 'اومال': '', 'يعني': '',
      'اعمل': 'اضف', 'عمل': 'اضافه', 'اعملي': 'اضف لي',
      'حاجه': 'شيء', 'حاجات': 'اشياء',
      'اكسبريس': 'سريع', 'يابني': '',
      'ع طول': 'فورا', 'علطول': 'فورا',
      'كام': 'كم', 'اد ايه': 'كم', 'قد ايه': 'كم',
      // Gulf Arabic (Saudi, Emirati, Kuwaiti, Qatari, Bahraini, Omani) → MSA
      'ابغي': 'اريد', 'ابغا': 'اريد', 'نبي': 'اريد', 'نبغي': 'اريد',
      'وش': 'ماذا', 'ايش': 'ماذا', 'ويش': 'ماذا',
      'ابي': 'اريد', 'ودي': 'اريد', 'ابا': 'اريد',
      'حيل': 'كثير', 'مره': 'جدا', 'واجد': 'كثير',
      'حلو': 'جيد', 'تمام': 'حسنا', 'اوكي': 'حسنا',
      'يالله': '', 'والله': '', 'ان شاء الله': '',
      'يا حبيبي': '', 'يا خوي': '', 'يا الغالي': '',
      'اخليك': 'اطلب منك', 'خلك': 'كن',
      'سو': 'افعل', 'سوي': 'افعل', 'سولي': 'افعل لي',
      'حط لي': 'اضف لي', 'حطلي': 'اضف لي',
      'وريني': 'اعرض لي', 'عطني': 'اعطني',
      'تكفا': '', 'تكفي': '',
      // Levantine Arabic (Syrian, Lebanese, Jordanian, Palestinian) → MSA
      'بدي': 'اريد', 'بدك': 'تريد', 'بدو': 'يريد',
      'اديش': 'كم', 'قديش': 'كم', 'اديه': 'كم',
      'هلق': 'الان', 'هلا': 'الان', 'هلاء': 'الان',
      'شو': 'ماذا', 'شوو': 'ماذا',
      'ليش': 'لماذا', 'وين': 'اين', 'لوين': 'الي اين',
      'متل': 'مثل', 'هيك': 'هكذا', 'مابعرف': 'لا اعرف',
      'معليش': '', 'ماشي': 'حسنا',
      'يعطيك العافيه': 'شكرا', 'تسلم': 'شكرا',
      'عملي': 'اضف لي',
      'فيني': 'استطيع', 'مافيني': 'لا استطيع',
      // Yemeni dialect → MSA
      'واش': 'ماذا', 'كان': 'كم', 'بكم': 'كم',
      'محد': 'لا احد', 'زي': 'مثل', 'عاد': '',
      // Maghrebi (Moroccan, Tunisian, Algerian) → MSA
      'بغيت': 'اريد', 'بغا': 'اريد', 'باش': 'لكي',
      'شحال': 'كم', 'فلوس': 'فلوس', 'كيفاش': 'كيف',
      'ياك': '', 'برك': 'فقط',
      // Common spoken shortcuts
      'يب': 'نعم', 'اي': 'نعم', 'اه': 'نعم',
      'لا2': 'لا', 'لاء': 'لا', 'لاا': 'لا',
      'ok': 'حسنا', 'اوكيه': 'حسنا', 'تمم': 'تمام',
      'plz': '', 'please': '', 'pls': '',
      'hi': 'مرحبا', 'hello': 'مرحبا', 'hey': 'مرحبا',
      'thanks': 'شكرا', 'thank you': 'شكرا', 'thx': 'شكرا',
    };
    for (final entry in dialectMap.entries) {
      s = s.replaceAll(entry.key, entry.value);
    }

    // Collapse multiple spaces
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Strips polite request prefixes from user input without affecting
  /// keyword matching. Applied ONLY to user input, not to stored keywords.
  static String _stripPrefixes(String s) {
    const prefixes = [
      'اريد ان اعرف ',
      'اريد ان ',
      'اريد اعرف ',
      'اريد ',
      'ممكن تقولي ',
      'ممكن توريني ',
      'ممكن تعرض ',
      'ممكن تساعدني ',
      'ممكن تضيف ',
      'ممكن تحذف ',
      'ممكن ',
      'لو سمحت ',
      'من فضلك ',
      'يا ريت ',
      'يا ليت ',
      'خلني اشوف ',
      'خلني اعرف ',
      'خلني ',
      'خليني ',
      'حاب اعرف ',
      'حاب اشوف ',
      'حاب اضيف ',
      'حاب ',
      'حابب ',
      'محتاج اعرف ',
      'محتاج ',
      'قول لي ',
      'قولي ',
      'ورني ',
      'وريني ',
      'عرفني ',
      'اشرحلي ',
      'فهمني ',
      'وضحلي ',
      'طلعلي ',
      'جيبلي ',
      'كيف اقدر ',
      'افعل لي ',
      'سولي ',
      'اضف لي ',
      'حط لي ',
      'سجل لي ',
    ];
    for (final p in prefixes) {
      if (s.startsWith(p)) {
        s = s.substring(p.length);
        break;
      }
    }
    return s;
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Command Processing
  // ──────────────────────────────────────────────────────────────────────────

  AssistantResponse process({
    required String command,
    required FinanceProvider finance,
    required SettingsProvider settings,
  }) {
    final sym = settings.currencySymbol;
    final lower = _stripPrefixes(_normalize(command));

    // ── Handle ongoing multi-turn conversation ──────────────────────────
    if (_convState != _ConvState.idle) {
      return _handleConversation(lower, command, finance, settings, sym);
    }

    // ── Greeting ──────────────────────────────────────────────────────────
    if (_matches(lower, [
      'مرحبا', 'السلام عليكم', 'سلام عليكم', 'هلا', 'اهلا', 'اهلن',
      'صباح', 'مساء', 'كيف حالك', 'هاي', 'يا مساعد', 'مساعد',
      'مرحب', 'حياك', 'يا هلا', 'اهلين', 'سلام', 'هلو', 'هالو',
      // Expanded Arabic dialects
      'شلونك', 'شخبارك', 'شلون الحال', 'اشلونك', 'شكو ماكو',
      'عامل ايه', 'ايه الاخبار', 'اخبارك ايه', 'ازيك', 'اهلا بيك',
      'كيفك', 'شو اخبارك', 'مرحبا فيك', 'الله يحييك',
      'كيف الحال', 'وش مسوي', 'وش اخبارك', 'كيف حالتك',
      'يا اهلا', 'نورت', 'منور', 'سعيده', 'اسعد الله',
      'اسعد الله يومك', 'صباح النور', 'صباح الخير',
      'صباح الورد', 'مساء النور', 'مساء الخير',
      'عليكم السلام', 'السلام', 'مرحبتين', 'تحيه',
      'هلا والله', 'هلا وغلا', 'اهلا وسهلا', 'الله بالخير',
      'حياك الله', 'يا هلا والله', 'هلا بك', 'هلا فيك',
      'شكبرك', 'شحالك', 'لاباس', 'كي راك', 'كيراك',
      'يا مرحبا', 'اهلا بيكم', 'سلام خير',
    ])) {
      final hour = DateTime.now().hour;
      final timeGreeting = hour < 12
          ? 'صباح النور ☀️'
          : hour < 18
              ? 'أهلاً بك 👋'
              : 'مساء الخير 🌙';
      final remaining = finance.remainingBalance;
      final quickInfo = remaining < 0
          ? '\n⚠️ تنبيه: رصيدك سالب! قل "تنبيهات" لمعرفة التفاصيل.'
          : '\n💰 رصيدك المتبقي: ${_fmt(remaining, sym)}';
      return AssistantResponse(
        message: '$timeGreeting أنا مساعدك المالي الذكي فلوسك 🤖$quickInfo\n\n'
            'أستطيع مساعدتك بـ:\n'
            '• إضافة مصاريف ("أضف مصروف 50 طعام")\n'
            '• إضافة دخل ("أضف دخل 1000000 راتب")\n'
            '• إضافة استقطاعات ("أضف استقطاع 50000 تأمين")\n'
            '• إدارة المحافظ والديون\n'
            '• عرض الرصيد والتقارير والتنبيهات\n'
            '• نصائح مالية ذكية وملخص اليوم\n\n'
            'قل "مساعدة" لكل الأوامر 💬',
      );
    }

    // ── Thank you ─────────────────────────────────────────────────────────
    if (_matches(lower, [
      'شكرا', 'يعطيك العافيه', 'ممتاز', 'احسنت', 'تسلم', 'مشكور',
      'الله يعافيك', 'يسلمو', 'جزاك الله', 'بارك الله',
      // Expanded
      'شكرا جزيلا', 'الف شكر', 'تسلم ايدك', 'يسلم ديياتك',
      'الله يجزاك خير', 'يعافيك', 'تستاهل', 'عاشت ايدك',
      'اللهم بارك', 'ماقصرت', 'ما قصرت', 'ربنا يخليك',
      'ربي يحفظك', 'يرحم والديك', 'الله يرضى عليك',
      'تسلم يا غالي', 'مشكور يالغالي', 'كفيت ووفيت',
      'حلو', 'رايع', 'رائع', 'عظيم', 'جميل', 'ابدعت',
      'الله يوفقك', 'جزيل الشكر', 'الف الف شكر',
      'طيب شكرا', 'يسلمو ايديك', 'تسلم يمينك',
      'ايوه كويس', 'حلو عاشت', 'عاشت', 'يعطيك الف عافيه',
    ])) {
      final replies = [
        'العفو! أنا دائماً هنا لمساعدتك 😊',
        'على الرحب والسعة! لا تتردد بالسؤال 🌟',
        'سعيد بمساعدتك! هل تحتاج شيء آخر؟ 💙',
      ];
      return AssistantResponse(
          message: replies[_random.nextInt(replies.length)]);
    }

    // ── Balance / Remaining ────────────────────────────────────────────────
    if (_matches(lower, [
      'رصيدي', 'كم بقي', 'المتبقي', 'ما تبقي', 'باقي', 'الرصيد',
      'كم عندي', 'كم معي', 'كم فلوسي', 'فلوسي', 'كم باقي',
      'المبلغ المتبقي', 'كم متبقي', 'كم فاضل', 'باقي كم', 'عندي كم', 'رصيد',
      // Expanded dialects & variations
      'كم معايا', 'كم عندي فلوس', 'كم فاضل معي', 'وريني الرصيد',
      'شوف رصيدي', 'الفلوس', 'فلوسي كم', 'الحساب', 'حسابي',
      'كم في حسابي', 'كم في الحساب', 'رصيد الحساب',
      'كم الباقي', 'كم الرصيد', 'كم رصيدي الحالي', 'رصيدي كم',
      'بقي معي كم', 'بقي كم لي', 'عندي رصيد', 'باقيلي كم',
      'كم فلوس عندي', 'كم مبلغ عندي', 'كم المبلغ الباقي',
      'ابي اعرف رصيدي', 'وش رصيدي', 'كيف رصيدي', 'شوف الرصيد',
      'طلعلي الرصيد', 'عندي فلوس', 'كم فلوس', 'كم باقي معي',
      'كم باقي لي', 'كم متبقي لي', 'كم الفلوس',
      'كم عندي باقي', 'الفلوس المتبقيه', 'مبلغي', 'كم مبلغي',
      'اشكد عندي', 'اشكد باقي', 'شحال عندي', 'شحال الباقي',
    ])) {
      final remaining = finance.remainingBalance;
      final income = finance.totalMonthlyIncome;
      final pct = income > 0 ? (remaining / income * 100) : 0.0;
      final emoji = remaining < 0
          ? '⚠️'
          : remaining < income * 0.2
              ? '⚡'
              : '✅';
      String advice = '';
      if (remaining < 0) {
        advice = '\n💡 تجاوزت ميزانيتك! حاول تقليل المصاريف.';
      } else if (pct < 20) {
        advice = '\n💡 رصيدك منخفض، حاول ترشيد الإنفاق بقية الشهر.';
      }
      return AssistantResponse(
        message: '$emoji الرصيد المتبقي هذا الشهر:\n'
            '**${_fmt(remaining, sym)}**\n'
            'من أصل ${_fmt(income, sym)} دخل شهري '
            '(${pct.toStringAsFixed(0)}% متبقي).$advice',
      );
    }

    // ── Income ────────────────────────────────────────────────────────────
    if (_matches(lower, [
      'دخلي', 'راتبي', 'مصادر الدخل', 'كم دخلي', 'كم راتبي',
      'الدخل', 'الراتب', 'كم الراتب', 'كم الدخل', 'دخل الشهر',
      'راتب الشهر', 'مصادر دخلي', 'كم يجيني', 'كم استلم', 'معاشي', 'كم معاشي',
      // Expanded
      'مدخولي', 'كم يدخلي', 'ايرادي', 'الايرادات', 'كم الايراد',
      'مرتبي', 'كم مرتبي', 'قبض', 'كم قبضت', 'قبوضاتي',
      'استلامي', 'كم استلمت', 'واردات', 'الوارد', 'كم الوارد',
      'مصدر الدخل', 'دخل شهري', 'دخلي الشهري', 'كم يجيلي',
      'كم اجيلي', 'كم ينزل لي', 'كم ينزلي', 'كم يجي لي',
      'الراتب كم', 'المعاش كم', 'كم يطلع لي', 'كم يدخل لي',
      'اجمالي دخلي', 'اجمالي الدخل', 'مجموع الدخل',
      'اشكد دخلي', 'شكد راتبي', 'شحال دخلي',
    ])) {
      final sources = finance.activeIncomeSources;
      String details = '';
      if (sources.length <= 3) {
        details = sources
            .map((s) => '  • ${s.name}: ${_fmt(s.amount, sym)}')
            .join('\n');
        if (details.isNotEmpty) details = '\n$details';
      }
      return AssistantResponse(
        message: '💰 إجمالي دخلك الشهري:\n'
            '**${_fmt(finance.totalMonthlyIncome, sym)}**\n'
            'من ${sources.length} مصدر دخل.$details',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 1}),
      );
    }

    // ── Expenses this month ────────────────────────────────────────────────
    if (_matches(lower, [
      'مصاريف', 'مصروفاتي', 'كم انفقت', 'كم صرفت', 'مصاريفي',
      'المصروفات', 'المصاريف', 'انفاق', 'انفاقي',
      'كم صرفت الشهر', 'مصروفات الشهر', 'مصاريف الشهر',
      'كم مصاريفي', 'كم طلعت', 'كم دافع', 'كم راح',
      'وين راحت فلوسي', 'فين فلوسي', 'مصروفي',
      // Expanded
      'مصروفاتي الشهريه', 'كم خسرت', 'كم ضاع', 'فلوس راحت',
      'فلوسي وين', 'حساب المصاريف', 'اجمالي المصاريف',
      'كم دفعت', 'كم طالع', 'منصرفاتي', 'المنصرفات',
      'نفقاتي', 'النفقات', 'كم نفقاتي', 'كم البذل',
      'كم الصرف', 'مصاريفي هالشهر', 'مصاريف هالشهر',
      'كم الانفاق', 'فلوسي راحت وين', 'وين تروح فلوسي',
      'مصروفاتي كم', 'المصاريف كم', 'كم المصروفات',
      'مجموع مصاريفي', 'اجمالي مصاريفي', 'عرض المصاريف',
      'شكد صرفت', 'اشكد مصاريفي', 'شحال مصاريفي',
    ])) {
      final total = finance.totalCurrentMonthExpenses;
      final count = finance.currentMonthExpenses.length;
      final dailyAvg = count > 0 ? total / DateTime.now().day : 0.0;
      return AssistantResponse(
        message: '💸 مصاريفك هذا الشهر:\n'
            '**${_fmt(total, sym)}**\n'
            '$count عملية سُجِّلت.\n'
            '📅 المعدل اليومي: ${_fmt(dailyAvg, sym)}',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 2}),
      );
    }

    // ── Deductions ────────────────────────────────────────────────────────
    if (_matches(lower, [
      'خصوماتي', 'الاستقطاعات', 'الخصومات', 'استقطاعاتي',
      'كم خصوماتي', 'خصم', 'خصومات', 'استقطاع', 'كم الخصم',
      'كم الاستقطاع', 'كم يخصمون', 'كم ينقص', 'اقتطاع', 'اقتطاعات',
      // Expanded
      'كم ياخذون', 'كم يقتطعون', 'مبلغ الخصم',
      'مجموع الخصومات', 'اجمالي الخصومات', 'اجمالي الاستقطاعات',
      'كم يخصم', 'كم مفروض علي', 'كم مستقطع', 'المستقطعات',
      'الاقتطاعات الشهريه', 'خصومات الشهر', 'خصم الراتب',
      'كم يخصمون من راتبي', 'اه القسط', 'الاقساط',
      'كم اقساطي', 'اقساطي الشهريه', 'كم يروح من راتبي',
      'شكد يخصمون', 'شحال الخصومات',
    ])) {
      return AssistantResponse(
        message: '✂️ إجمالي خصوماتك الشهرية:\n'
            '**${_fmt(finance.totalMonthlyDeductions, sym)}**\n'
            '${finance.deductionPercentage.toStringAsFixed(1)}% من راتبك.',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 3}),
      );
    }

    // ── Net income ────────────────────────────────────────────────────────
    if (_matches(lower, [
      'صافي الراتب', 'صافي الدخل', 'بعد الخصومات', 'صافي', 'الصافي',
      'بعد الخصم', 'بعد الاستقطاع', 'الراتب الصافي',
      'كم يوصلني', 'كم استلم صافي',
      // Expanded
      'الدخل الصافي', 'كم الصافي', 'كم استلم بعد الخصم',
      'كم يوصلي', 'كم يطلع لي صافي', 'كم ينزل لي صافي',
      'الراتب بعد الاستقطاعات', 'ماذا يتبقي من راتبي',
      'كم استلم بعد الخصومات', 'المبلغ الصافي',
      'صافي المبلغ', 'كم يجيني صافي', 'كم يجيلي صافي',
    ])) {
      return AssistantResponse(
        message: '📊 صافي دخلك بعد الخصومات:\n'
            '**${_fmt(finance.netIncome, sym)}**',
      );
    }

    // ── Navigate to reports ────────────────────────────────────────────────
    if (_matches(lower, [
      'تقارير', 'الاحصائيات', 'احصائيات', 'تحليل', 'التقارير',
      'تحليلات', 'احصاء', 'تقرير', 'ابي تقرير', 'عرض التقارير',
      'الرسوم البيانيه', 'رسم بياني',
      // Expanded
      'تقرير شهري', 'تقرير مالي', 'تحليل مالي', 'احصائياتي',
      'عرض الاحصائيات', 'الرسوم', 'رسومات', 'مخططات',
      'مخطط', 'التحليل', 'شارت', 'الشارت', 'بيانات ماليه',
      'فتح التقارير', 'وريني التقارير', 'تقرير الشهر',
      'قرير الشهر', 'اعرض التقارير', 'شوف التقارير',
    ])) {
      return const AssistantResponse(
        message: '📈 انتقلت إلى شاشة الإحصائيات.',
        action: AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 4}),
      );
    }

    // ── Navigate to home ──────────────────────────────────────────────────
    if (_matches(lower, [
      'الرئيسيه',
      'لوحه التحكم',
      'البدايه',
      'الصفحه الرئيسيه',
      'ارجع',
      'رجعني',
      'الرئيسي',
      'الصفحه الاولي',
      'روح للرئيسيه',
      'ارجعني',
      'الداشبورد',
    ])) {
      return const AssistantResponse(
        message: '🏠 انتقلت إلى لوحة التحكم.',
        action: AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 0}),
      );
    }

    // ── Top category ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'اكثر شيء صرفت',
      'اعلي فئه',
      'اكثر مصاريف',
      'اكثر انفاق',
      'وين صرفت',
      'فين راحت فلوسي',
      'اكثر فئه',
      'اعلي مصروف',
      'اكبر مصروف',
      'فئه الانفاق',
      'على ايش صرفت',
      'علي ايش صرفت',
      'وين تروح فلوسي',
      'اكثر صرف',
    ])) {
      final top = finance.topExpenseCategories;
      if (top.isEmpty) {
        return const AssistantResponse(
            message: 'لا توجد مصاريف مسجلة هذا الشهر.');
      }
      final lines = top
          .take(3)
          .map((c) => '  • ${c.key}: ${_fmt(c.value, sym)}')
          .join('\n');
      return AssistantResponse(
        message: '📊 أكثر فئات الإنفاق هذا الشهر:\n$lines',
      );
    }

    // ── Savings goals ────────────────────────────────────────────────────
    if (_matches(lower, [
      'اهدافي', 'الاهداف', 'كم ادخرت', 'الادخار', 'اهداف التوفير',
      'التوفير', 'هدف', 'هدفي', 'توفيري', 'ادخاري', 'كم وفرت',
      'اهداف الادخار', 'بقي كم عالهدف', 'كم جمعت',
      // Expanded
      'كم وصلت للهدف', 'هل حققت الهدف', 'نسبه الادخار',
      'كم الادخار', 'المدخرات', 'مدخراتي', 'كم مدخراتي',
      'تقدم الهدف', 'اهدافي الماليه', 'كم جمعت للهدف',
      'وريني الاهداف', 'عرض الاهداف', 'شوف الاهداف',
      'الحصاله', 'حصالتي', 'كم في الحصاله',
      'كم بقي على الهدف', 'الهدف كم بقي', 'شكد جمعت',
    ])) {
      final goals = finance.activeGoals;
      if (goals.isEmpty) {
        return const AssistantResponse(
          message: '🎯 لا توجد أهداف ادخار حالية.\n'
              'يمكنك إضافة هدف جديد من شاشة الأهداف!',
          action: AssistantAction(
              type: AssistantActionType.navigate, data: {'tab': 2}),
        );
      }
      final totalSaved = finance.totalSaved;
      final totalTarget = finance.totalGoalTarget;
      final pct = totalTarget > 0
          ? (totalSaved / totalTarget * 100).toStringAsFixed(0)
          : '0';
      final goalLines = goals.take(3).map((g) {
        final gPct = g.targetAmount > 0
            ? (g.savedAmount / g.targetAmount * 100).toStringAsFixed(0)
            : '0';
        return '  • ${g.name}: ${_fmt(g.savedAmount, sym)} / ${_fmt(g.targetAmount, sym)} ($gPct%)';
      }).join('\n');
      return AssistantResponse(
        message: '🎯 أهداف الادخار:\n$goalLines\n\n'
            '💰 إجمالي المدّخر: ${_fmt(totalSaved, sym)} ($pct% من الأهداف)',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 2}),
      );
    }

    // ── Monthly comparison ─────────────────────────────────────────────────
    if (_matches(lower, [
      'مقارنه',
      'الشهر الماضي',
      'الشهر اللي قبل',
      'مقارنه بالشهر',
      'فرق المصاريف',
      'مقارنه شهريه',
      'الشهر السابق',
      'قارن',
      'قارن المصاريف',
      'كم الفرق',
      'يختلف عن الشهر',
    ])) {
      final current = finance.totalCurrentMonthExpenses;
      final previous = finance.totalPreviousMonthExpenses;
      final diff = current - previous;
      final emoji = diff > 0
          ? '📈'
          : diff < 0
              ? '📉'
              : '➡️';
      final direction = diff > 0
          ? 'أكثر'
          : diff < 0
              ? 'أقل'
              : 'نفس المبلغ';
      final pct =
          previous > 0 ? (diff.abs() / previous * 100).toStringAsFixed(0) : '0';
      return AssistantResponse(
        message: '$emoji مقارنة المصاريف:\n'
            'هذا الشهر: **${_fmt(current, sym)}**\n'
            'الشهر الماضي: **${_fmt(previous, sym)}**\n'
            'الفرق: ${_fmt(diff.abs(), sym)} $direction ($pct%)',
      );
    }

    // ── Daily average ────────────────────────────────────────────────────
    if (_matches(lower, [
      'معدل يومي',
      'معدل الصرف',
      'المعدل اليومي',
      'كم اصرف باليوم',
      'معدل انفاقي',
      'كم يوميا',
      'معدل الانفاق',
      'كم اصرف يوميا',
      'المتوسط اليومي',
      'كم بالمتوسط',
    ])) {
      final total = finance.totalCurrentMonthExpenses;
      final dayOfMonth = DateTime.now().day;
      final avg = dayOfMonth > 0 ? total / dayOfMonth : 0.0;
      final daysLeft =
          DateTime(DateTime.now().year, DateTime.now().month + 1, 0).day -
              dayOfMonth;
      final remaining = finance.remainingBalance;
      final dailyBudget = daysLeft > 0 ? remaining / daysLeft : 0.0;
      return AssistantResponse(
        message: '📅 معدل إنفاقك اليومي:\n'
            '**${_fmt(avg, sym)}** في اليوم\n'
            'المتبقي لبقية الشهر ($daysLeft يوم):\n'
            '💡 يمكنك صرف ${_fmt(dailyBudget > 0 ? dailyBudget : 0, sym)} يومياً.',
      );
    }

    // ── Budget overspend / alerts ────────────────────────────────────────
    if (_matches(lower, [
      'تجاوز الميزانيه',
      'تنبيهات',
      'تحذيرات',
      'تجاوزت',
      'الفئات المتجاوزه',
      'تنبيه',
      'تجاوز',
      'هل تجاوزت',
      'تحذير',
      'الميزانيه تجاوزت',
      'فيه تجاوز',
      'منبهات',
    ])) {
      final overspent = <String>[];
      final nearLimit = <String>[];
      for (final b in finance.budgets) {
        final spent = finance.getSpentForCategory(b.category);
        final usage = b.amount > 0 ? spent / b.amount : 0.0;
        if (usage >= 1.0) {
          overspent.add(
              '  🔴 ${b.category}: ${_fmt(spent, sym)} / ${_fmt(b.amount, sym)}');
        } else if (usage >= 0.8) {
          nearLimit.add(
              '  🟡 ${b.category}: ${_fmt(spent, sym)} / ${_fmt(b.amount, sym)} (${(usage * 100).toStringAsFixed(0)}%)');
        }
      }
      if (overspent.isEmpty && nearLimit.isEmpty) {
        return const AssistantResponse(
          message:
              '✅ ممتاز! جميع ميزانياتك ضمن الحدود المسموحة. استمر هكذا! 🎉',
        );
      }
      final msg = StringBuffer('⚠️ تنبيهات الميزانية:\n');
      if (overspent.isNotEmpty) {
        msg.write('\nتجاوزت الحد:\n${overspent.join('\n')}');
      }
      if (nearLimit.isNotEmpty) {
        msg.write('\nقاربت على التجاوز:\n${nearLimit.join('\n')}');
      }
      return AssistantResponse(message: msg.toString());
    }

    // ── Financial tips ─────────────────────────────────────────────────────
    if (_matches(lower, [
      'نصيحه',
      'نصائح',
      'نصيحه ماليه',
      'انصحني',
      'ايش تنصحني',
      'عطني نصيحه',
      'فكره توفير',
      'نصيحتك',
      'افكار',
      'اقتراح',
      'كيف اوفر',
      'كيف اقلل',
      'ساعدني اوفر',
      'عندك نصيحه',
      'ممكن نصيحه',
    ])) {
      return AssistantResponse(message: _getSmartTip(finance, sym));
    }

    // ── Financial health score ──────────────────────────────────────────
    if (_matches(lower, [
      'صحتي الماليه',
      'تقييم مالي',
      'وضعي المالي',
      'كيف وضعي',
      'تقييمي',
      'صحه ماليه',
      'حالتي الماليه',
      'تقييم',
      'كيف حالتي',
      'سكور',
      'النقاط',
      'درجتي',
    ])) {
      return AssistantResponse(message: _getFinancialHealth(finance, sym));
    }

    // ── Last expenses ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'اخر المصاريف',
      'اخر العمليات',
      'اخر عمليه',
      'اخر مصروف',
      'ايش اشتريت',
      'اخر شي صرفته',
      'اخر المعاملات',
      'اخر عمليه شراء',
      'اخر مشترياتي',
      'وش اشتريت',
      'اخر شي',
    ])) {
      final recent = finance.recentExpenses;
      if (recent.isEmpty) {
        return const AssistantResponse(
            message: 'لم تسجل أي مصاريف بعد هذا الشهر.');
      }
      final lines = recent
          .take(5)
          .map((e) => '  • ${e.title} – ${_fmt(e.amount, sym)} (${e.category})')
          .join('\n');
      return AssistantResponse(
        message: '🧾 آخر المصاريف:\n$lines',
      );
    }

    // ── Add income (smart conversational flow) ───────────────────────────
    // MUST come before generic "أضف" expense handler to avoid false matches
    if (_matches(lower, [
      'اضف دخل', 'سجل دخل', 'اضف راتب', 'سجل راتب',
      'دخل جديد', 'راتب جديد', 'اضافه دخل', 'ضيف دخل',
      'حط دخل', 'اضف مصدر دخل', 'مصدر دخل جديد',
      'ابي اضيف دخل', 'اريد اضافه دخل', 'ابي اسجل دخل',
      'سجل لي دخل', 'اضف معاش', 'ضيف راتب',
      // Expanded
      'اضف ايراد', 'سجل ايراد', 'دخل اضافي', 'اضف دخل اضافي',
      'اضف مكافاه', 'سجل مكافاه', 'اضف علاوه', 'سجل علاوه',
      'اضف ربح', 'سجل ربح', 'اضف عموله', 'سجل عموله',
      'اضف استثمار', 'سجل استثمار', 'اضف تجاره', 'سجل تجاره',
      'اضف ايجار', 'سجل ايجار', 'اضف بونس', 'سجل بونس',
      'مكافاه جديده', 'علاوه جديده', 'عموله جديده',
      'حط لي دخل', 'اضف لي دخل', 'دخل جديد وصل',
      'استلمت راتب', 'نزل الراتب', 'جاني راتب', 'وصلني راتب',
      'جاني دخل', 'وصلني دخل', 'قبضت راتب', 'قبضت دخل',
    ])) {
      final parsed = _parseAddIncome(lower);
      if (parsed != null) {
        return AssistantResponse(
          message: '✅ تم إضافة مصدر دخل جديد:\n'
              '📝 ${parsed['name']}\n'
              '💰 ${_fmt(parsed['amount'] as double, sym)}\n'
              '📂 ${parsed['type'] == 'salary' ? 'راتب' : 'دخل إضافي'}\n\n'
              '💬 هل تريد إضافة شيء آخر؟',
          action: AssistantAction(
            type: AssistantActionType.addIncome,
            data: parsed,
          ),
        );
      }
      _convState = _ConvState.awaitingAmount;
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addIncome;
      if (_matches(lower, ['راتب', 'معاش'])) {
        _pendingData['type'] = 'salary';
        _pendingData['name'] = 'راتب';
      }
      return const AssistantResponse(
        message: '➕ إضافة مصدر دخل جديد!\n\n'
            'كم المبلغ؟ 💰\n'
            '(قل الرقم فقط، مثال: 500000 أو مليون)\n\n'
            '(قل "إلغاء" للتراجع)',
      );
    }

    // ── Add deduction (smart conversational flow) ────────────────────────
    // MUST come before generic "أضف" expense handler to avoid false matches
    if (_matches(lower, [
      'اضف استقطاع', 'سجل استقطاع', 'اضف خصم', 'استقطاع جديد',
      'خصم جديد', 'اضافه استقطاع', 'ضيف استقطاع', 'حط استقطاع',
      'ابي اضيف استقطاع', 'اريد اضافه استقطاع',
      'سجل لي استقطاع', 'اضف قسط', 'سجل قسط', 'قسط جديد',
      'ضيف خصم', 'اضف تامين', 'سجل تامين', 'اضف اشتراك',
      // Expanded
      'اضف قسط سياره', 'سجل قسط سياره', 'اضف قسط بيت',
      'سجل قسط بيت', 'اضف قسط قرض', 'سجل قسط قرض',
      'اضف ايجار', 'سجل ايجار', 'اضف فواتير', 'سجل فواتير',
      'اضف اشتراك شهري', 'اضف عضويه', 'اضف جيم',
      'اضف نادي', 'اضف اشتراك انترنت', 'اضف فاتوره شهريه',
      'اضف كهرباء شهري', 'اضف زكاه', 'اضف ادخار شهري',
      'اضف توفير شهري', 'اضف تعليم', 'اضف مدرسه',
      'حط لي استقطاع', 'اضف لي استقطاع', 'خصم شهري جديد',
    ])) {
      final parsed = _parseAddDeduction(lower);
      if (parsed != null) {
        return AssistantResponse(
          message: '✅ تم إضافة استقطاع جديد:\n'
              '📝 ${parsed['name']}\n'
              '💰 ${_fmt(parsed['amount'] as double, sym)}\n'
              '📂 ${parsed['category']}\n\n'
              '💬 هل تريد إضافة شيء آخر؟',
          action: AssistantAction(
            type: AssistantActionType.addDeduction,
            data: parsed,
          ),
        );
      }
      _convState = _ConvState.awaitingAmount;
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addDeduction;
      final detectedDedCat = _matchDeductionCategory(lower);
      if (detectedDedCat != 'أخرى') {
        _pendingData['category'] = detectedDedCat;
        _pendingData['name'] = detectedDedCat;
      }
      return const AssistantResponse(
        message: '➕ إضافة استقطاع جديد!\n\n'
            'كم المبلغ؟ 💰\n'
            '(قل الرقم فقط، مثال: 100000 أو مائة ألف)\n\n'
            '(قل "إلغاء" للتراجع)',
      );
    }

    // ── Add expense (smart conversational flow) ──────────────────────────
    if (_matches(lower, [
      'اضف', 'سجل', 'دفعت', 'اشتريت', 'صرفت', 'حط', 'ضيف',
      'اضافه', 'سجلي', 'ابي اضيف', 'اريد اضافه',
      'ابي اسجل', 'شريت', 'اخذت', 'دفعنا', 'مصروف جديد',
      'خلني اضيف', 'سجل مصروف', 'اضف مصروف',
      'شحنت', 'شحن', 'عبيت', 'شحنت الجوال', 'حطيت رصيد',
      'شحنت خط', 'رصيد جوال', 'شحن الهاتف',
      'فاتوره', 'دفعت فاتوره',
      // Expanded
      'صرفنا', 'حطلي', 'اضف لي', 'سجل لي', 'ضيف لي',
      'اضف عمليه', 'سجل عمليه', 'عمليه جديده',
      'مصروف جديد', 'دفعه جديده', 'خصموا مني',
      'راحت مني', 'طلعت مني', 'خرجت مني', 'خلصت',
      'بذلت', 'انفقت', 'اضف مصروف جديد',
      'سجل مصروف جديد', 'دفعت فلوس', 'طلعت فلوس',
      'راحت فلوس', 'صرفت فلوس', 'خليني اضيف',
      'شتريت', 'اخدت', 'جابت', 'طلبت', 'حجزت',
      'اشتركت', 'دفعت اشتراك', 'جددت اشتراك',
    ])) {
      final addMatch = _parseAddExpense(lower);
      if (addMatch != null) {
        return AssistantResponse(
          message: '✅ تم إضافة مصروف جديد:\n'
              '📝 ${addMatch['title']}\n'
              '💰 ${_fmt(addMatch['amount'] as double, sym)}\n'
              '📂 ${addMatch['category']}\n\n'
              '💬 هل تريد إضافة مصروف آخر؟',
          action: AssistantAction(
            type: AssistantActionType.addExpense,
            data: addMatch,
          ),
        );
      }
      _convState = _ConvState.awaitingAmount;
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addExpense;
      final detectedCat = _matchCategory(lower);
      if (detectedCat != 'أخرى') {
        _pendingData['category'] = detectedCat;
        _pendingData['title'] = detectedCat;
      }
      return const AssistantResponse(
        message: '➕ إضافة مصروف جديد!\n\n'
            'كم المبلغ؟ 💰\n'
            '(قل الرقم فقط، مثال: 50 أو مائة)\n\n'
            '(قل "إلغاء" للتراجع)',
      );
    }

    // ── Budget summary ────────────────────────────────────────────────────
    if (_matches(lower, [
      'ميزانيتي',
      'الميزانيه',
      'بدجت',
      'ميزانيه',
      'كم الميزانيه',
      'حد الميزانيه',
      'بدجتي'
    ])) {
      final totalBudget = finance.budgets.fold(0.0, (s, b) => s + b.amount);
      final spent = finance.totalCurrentMonthExpenses;
      final remaining = totalBudget - spent;
      final pct = totalBudget > 0 ? (spent / totalBudget * 100) : 0.0;
      return AssistantResponse(
        message: '💼 الميزانية الشهرية:\n'
            'الإجمالي: **${_fmt(totalBudget, sym)}**\n'
            'المصروف: **${_fmt(spent, sym)}** (${pct.toStringAsFixed(0)}%)\n'
            'المتبقي: **${_fmt(remaining, sym)}**',
      );
    }

    // ── Help ──────────────────────────────────────────────────────────────
    if (_matches(lower, [
      'مساعده',
      'help',
      'ماذا تعرف',
      'ما الذي تستطيع',
      'اوامر',
      'كيف استخدمك',
      'وش تقدر تسوي',
      'ايش تقدر',
      'خيارات',
      'القائمه',
      'ممكن تساعدني',
      'شنو تقدر',
    ])) {
      return const AssistantResponse(
        message: '🤖 أستطيع مساعدتك بالآتي:\n\n'
            '💰 الحسابات:\n'
            '• "كم رصيدي؟" – الرصيد المتبقي\n'
            '• "كم دخلي؟" – إجمالي الدخل\n'
            '• "مصاريفي" – مصاريف الشهر\n'
            '• "خصوماتي" – الاستقطاعات\n'
            '• "صافي الراتب" – بعد الخصومات\n\n'
            '📊 التحليل:\n'
            '• "أكثر فئة إنفاق" – الفئة الأعلى\n'
            '• "مقارنة بالشهر الماضي"\n'
            '• "المعدل اليومي" | "ملخص اليوم"\n'
            '• "ملخص الأسبوع" – تقرير أسبوعي\n'
            '• "تنبيهات الميزانية"\n'
            '• "صحتي المالية" | "تقرير يومي صوتي"\n\n'
            '➕ الإضافة:\n'
            '• "أضف مصروف 50 طعام"\n'
            '• "أضف دخل 1000000 راتب"\n'
            '• "أضف استقطاع 50000 تأمين"\n'
            '• "أضف للهدف 100000" – إيداع ادخار\n\n'
            '💳 المحافظ:\n'
            '• "رصيد المحافظ" – عرض الأرصدة\n'
            '• "أضف للمحفظة 200" – إيداع\n'
            '• "اسحب من الماستر 100" – سحب\n'
            '• "حول من الراتب للمحفظة 500"\n\n'
            '📋 الديون:\n'
            '• "سجل دين على أحمد 100"\n'
            '• "ديوني" – ملخص الديون\n'
            '• "سدد 50 لـ أحمد"\n\n'
            '🗑️ الحذف:\n'
            '• "احذف آخر مصروف"\n\n'
            '🎯 أخرى:\n'
            '• "أهدافي" | "آخر المصاريف"\n'
            '• "نصيحة مالية" | "حفزني"',
      );
    }

    // ── Phone recharge / شحن ──────────────────────────────────────────
    if (_matches(lower, [
      'شحن',
      'شحنت',
      'عبيت',
      'شحنت الجوال',
      'رصيد جوال',
      'شحنت الخط',
      'شحن الهاتف',
      'شحنت خط',
      'عبيت الخط',
      'شحنت رصيد',
      'حطيت رصيد',
      'شحن خط',
      'شحن جوال',
    ])) {
      final amount = _extractAmount(lower);
      if (amount != null && amount > 0) {
        return AssistantResponse(
          message: '📱 تم تسجيل شحن رصيد:\n'
              '💰 ${_fmt(amount, sym)}\n'
              '📂 مسكن وفواتير\n\n'
              '💬 هل تريد شيء آخر؟',
          action: AssistantAction(
            type: AssistantActionType.addExpense,
            data: {
              'amount': amount,
              'category': 'مسكن وفواتير',
              'title': 'شحن رصيد'
            },
          ),
        );
      }
      _pendingData['category'] = 'مسكن وفواتير';
      _pendingData['title'] = 'شحن رصيد';
      _pendingActionType = AssistantActionType.addExpense;
      _convState = _ConvState.awaitingAmount;
      return const AssistantResponse(
        message: '📱 شحن رصيد!\nكم مبلغ الشحن؟ 💰\n(قل الرقم فقط)',
      );
    }

    // ── Dark mode / Theme ───────────────────────────────────────────────
    if (_matches(lower, [
      'الوضع الداكن',
      'الوضع المظلم',
      'وضع ليلي',
      'وضع داكن',
      'دارك مود',
      'نايت مود',
      'فعل الداكن',
      'الغ الداكن',
      'غير اللون',
      'غير الثيم',
      'الوضع الفاتح',
      'لون التطبيق',
      'مظهر التطبيق',
      'ثيم',
      'الاعدادات',
    ])) {
      return const AssistantResponse(
        message: '🎨 للتحكم بمظهر التطبيق انتقل إلى الإعدادات.\n\n'
            'يمكنك تفعيل:\n'
            '• الوضع الداكن يدوياً\n'
            '• الوضع الداكن التلقائي (ليلاً 8م - 6ص)\n'
            '• تغيير العملة\n'
            '• تحديد سقف يومي للمصروفات',
      );
    }

    // ── Currency ────────────────────────────────────────────────────────
    if (_matches(lower, [
      'العمله',
      'تغيير العمله',
      'غير العمله',
      'عمله',
      'دينار',
      'ريال',
      'دولار',
      'درهم',
      'جنيه',
    ])) {
      return AssistantResponse(
        message: '💱 العملة الحالية: $sym\n\n'
            'لتغيير العملة، انتقل إلى الإعدادات.\n'
            'العملات المتاحة: ع.د، ر.س، د.إ، \$، € وأكثر.',
      );
    }

    // ── Motivation ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'حفزني',
      'تحفيز',
      'شجعني',
      'حماس',
      'محتاج تشجيع',
      'كلمه حلوه',
      'ارفع معنوياتي',
      'محبط',
      'زهقت',
    ])) {
      final msgs = [
        '🌟 "المال أداة وليس هدفاً. أنت تبني مستقبلك بكل قرار مالي ذكي!"',
        '💪 "كل ريال تدخره اليوم هو خطوة نحو الحرية المالية. استمر!"',
        '🚀 "أنت هنا تتابع مصاريفك وهذا أفضل من 90% من الناس!"',
        '🎯 "الثراء ليس في كم تكسب، بل في كم تدخر. وأنت على الطريق الصحيح!"',
        '⭐ "لا تقارن نفسك بالآخرين. أنت اليوم أفضل من أمس!"',
        '🏆 "كل حكيم مالي بدأ من حيث تقف الآن. الخطوة الأولى هي الأهم!"',
      ];
      return AssistantResponse(message: msgs[_random.nextInt(msgs.length)]);
    }

    // ── Delete last expense ──────────────────────────────────────────────
    if (_matches(lower, [
      'احذف اخر مصروف',
      'امسح اخر مصروف',
      'الغ اخر مصروف',
      'حذف اخر عمليه',
      'امسح اخر عمليه',
      'تراجع عن المصروف',
      'الغي المصروف',
      'حذف المصروف الاخير',
      'امسح المصروف الاخير',
    ])) {
      final recent = finance.recentExpenses;
      if (recent.isEmpty) {
        return const AssistantResponse(
            message: '❌ لا توجد مصاريف مسجلة لحذفها.');
      }
      final last = recent.first;
      return AssistantResponse(
        message: '🗑️ تم حذف آخر مصروف:\n'
            '📝 ${last.title}\n'
            '💰 ${_fmt(last.amount, sym)}\n'
            '📂 ${last.category}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.deleteExpense,
          data: {'id': last.id},
        ),
      );
    }

    // ── Deposit to savings goal ──────────────────────────────────────────
    if (_matches(lower, [
      'ايداع للهدف',
      'اضف للهدف',
      'حط في الهدف',
      'ادخر',
      'وفر',
      'حط في التوفير',
      'اضف توفير',
      'اضف ادخار',
      'ايداع ادخار',
      'حط ادخار',
      'ضيف للهدف',
    ])) {
      final goals = finance.activeGoals;
      if (goals.isEmpty) {
        return const AssistantResponse(
          message: '🎯 لا توجد أهداف ادخار نشطة.\n'
              'أنشئ هدفاً جديداً من شاشة الأهداف أولاً!',
          action: AssistantAction(
              type: AssistantActionType.navigate, data: {'tab': 2}),
        );
      }
      final amount = _extractAmount(lower);
      if (amount != null && amount > 0 && goals.length == 1) {
        return AssistantResponse(
          message:
              '✅ تم إيداع ${_fmt(amount, sym)} في هدف "${goals.first.name}"!\n'
              '📊 المدّخر: ${_fmt(goals.first.savedAmount + amount, sym)} / ${_fmt(goals.first.targetAmount, sym)}\n\n'
              '💬 هل تريد شيء آخر؟',
          action: AssistantAction(
            type: AssistantActionType.depositToGoal,
            data: {'id': goals.first.id, 'amount': amount},
          ),
        );
      }
      if (amount != null && amount > 0 && goals.length > 1) {
        final goalNames = goals
            .take(5)
            .map((g) =>
                '  • ${g.name} (${_fmt(g.savedAmount, sym)} / ${_fmt(g.targetAmount, sym)})')
            .join('\n');
        _pendingData['amount'] = amount;
        _pendingActionType = AssistantActionType.depositToGoal;
        _convState = _ConvState.awaitingName;
        return AssistantResponse(
          message: '💰 المبلغ: ${_fmt(amount, sym)}\n\n'
              'أي هدف تريد الإيداع فيه؟\n$goalNames\n\n'
              '(قل اسم الهدف)',
        );
      }
      // No amount specified
      _pendingData.clear();
      _pendingActionType = AssistantActionType.depositToGoal;
      _convState = _ConvState.awaitingAmount;
      final goalNames = goals.take(3).map((g) => '  • ${g.name}').join('\n');
      return AssistantResponse(
        message: '🎯 إيداع في هدف ادخار\n'
            'أهدافك النشطة:\n$goalNames\n\n'
            'كم تريد إيداع؟ 💰',
      );
    }

    // ── Wallet balance ──────────────────────────────────────────────────
    if (_matches(lower, [
      'رصيد المحفظه',
      'رصيد محفظتي',
      'كم في محفظتي',
      'كم بالمحفظه',
      'رصيد الماستر',
      'رصيد الماستر كارد',
      'كم بالماستر',
      'كم في الماستر',
      'المحافظ',
      'محافظي',
      'حساباتي',
      'رصيد الحسابات',
      'كم رصيد المحفظه',
      'كم رصيد الحساب',
      'رصيد البنك',
      'كم في البنك',
      'رصيد الراتب',
      'كم بالبطاقه',
      'رصيد البطاقه',
    ])) {
      final wallets = finance.activeWallets;
      if (wallets.isEmpty) {
        return const AssistantResponse(
          message: '💳 لا توجد محافظ مسجلة بعد.\n'
              'أضف محفظة من شاشة المحافظ للبدء!',
          action: AssistantAction(
              type: AssistantActionType.navigate, data: {'tab': 5}),
        );
      }
      final lines = wallets
          .map((w) => '  ${w.icon} ${w.name}: ${_fmt(w.balance, sym)}')
          .join('\n');
      return AssistantResponse(
        message: '💳 رصيد المحافظ:\n$lines\n\n'
            '💰 الإجمالي: **${_fmt(finance.totalWalletBalance, sym)}**',
        action: const AssistantAction(
            type: AssistantActionType.walletBalance, data: {}),
      );
    }

    // ── Deposit to wallet ───────────────────────────────────────────────
    if (_matches(lower, [
      'اضف للمحفظه',
      'ايداع محفظه',
      'ايداع في المحفظه',
      'حط في المحفظه',
      'اضف رصيد للمحفظه',
      'شحن المحفظه',
      'اضف للماستر',
      'ايداع ماستر',
      'حط في الماستر',
      'اضف للراتب',
      'ايداع للحساب',
      'حط في الحساب',
      'اضف رصيد',
      'عبي المحفظه',
      'زود الرصيد',
    ])) {
      final wallets = finance.activeWallets;
      if (wallets.isEmpty) {
        return const AssistantResponse(
          message: '💳 لا توجد محافظ. أضف محفظة أولاً من شاشة المحافظ!',
        );
      }
      final amount = _extractAmount(lower);
      // Detect which wallet
      Wallet? targetWallet;
      for (final w in wallets) {
        final wName = _normalize(w.name);
        if (lower.contains(wName) ||
            (w.type == 'mastercard' &&
                _matches(lower, ['ماستر', 'بطاقه', 'كارد'])) ||
            (w.type == 'wallet' && _matches(lower, ['محفظه', 'محفظتي'])) ||
            (w.type == 'salary' && _matches(lower, ['راتب', 'معاش'])) ||
            (w.type == 'bank' && _matches(lower, ['بنك', 'حساب']))) {
          targetWallet = w;
          break;
        }
      }
      if (amount != null && amount > 0 && targetWallet != null) {
        return AssistantResponse(
          message: '✅ تم إيداع ${_fmt(amount, sym)} في ${targetWallet.name}\n'
              '💰 الرصيد الجديد: ${_fmt(targetWallet.balance + amount, sym)}',
          action: AssistantAction(
            type: AssistantActionType.addToWallet,
            data: {'walletId': targetWallet.id, 'amount': amount},
          ),
        );
      }
      if (amount != null && amount > 0 && wallets.length == 1) {
        return AssistantResponse(
          message: '✅ تم إيداع ${_fmt(amount, sym)} في ${wallets.first.name}\n'
              '💰 الرصيد الجديد: ${_fmt(wallets.first.balance + amount, sym)}',
          action: AssistantAction(
            type: AssistantActionType.addToWallet,
            data: {'walletId': wallets.first.id, 'amount': amount},
          ),
        );
      }
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addToWallet;
      _convState = _ConvState.awaitingAmount;
      return const AssistantResponse(
        message: '💳 إيداع في محفظة!\n\nكم المبلغ؟ 💰',
      );
    }

    // ── Withdraw from wallet ────────────────────────────────────────────
    if (_matches(lower, [
      'اسحب من المحفظه',
      'سحب من المحفظه',
      'اسحب من الماستر',
      'سحب ماستر',
      'سحب من الحساب',
      'اسحب رصيد',
      'سحب رصيد',
      'سحب فلوس',
      'اسحب من البنك',
      'سحب من البنك',
    ])) {
      final wallets = finance.activeWallets;
      if (wallets.isEmpty) {
        return const AssistantResponse(
          message: '💳 لا توجد محافظ مسجلة بعد!',
        );
      }
      final amount = _extractAmount(lower);
      Wallet? targetWallet;
      for (final w in wallets) {
        final wName = _normalize(w.name);
        if (lower.contains(wName) ||
            (w.type == 'mastercard' && _matches(lower, ['ماستر', 'بطاقه'])) ||
            (w.type == 'wallet' && _matches(lower, ['محفظه', 'محفظتي'])) ||
            (w.type == 'salary' && _matches(lower, ['راتب'])) ||
            (w.type == 'bank' && _matches(lower, ['بنك', 'حساب']))) {
          targetWallet = w;
          break;
        }
      }
      targetWallet ??= wallets.first;
      if (amount != null && amount > 0) {
        return AssistantResponse(
          message: '✅ تم سحب ${_fmt(amount, sym)} من ${targetWallet.name}\n'
              '💰 الرصيد الجديد: ${_fmt(targetWallet.balance - amount, sym)}',
          action: AssistantAction(
            type: AssistantActionType.withdrawFromWallet,
            data: {'walletId': targetWallet.id, 'amount': amount},
          ),
        );
      }
      _pendingData.clear();
      _pendingData['walletId'] = targetWallet.id;
      _pendingData['walletName'] = targetWallet.name;
      _pendingActionType = AssistantActionType.withdrawFromWallet;
      _convState = _ConvState.awaitingAmount;
      return AssistantResponse(
        message: '💳 سحب من ${targetWallet.name}\n\nكم تريد سحب؟ 💰',
      );
    }

    // ── Transfer between wallets ────────────────────────────────────────
    if (_matches(lower, [
      'حول من',
      'تحويل من',
      'انقل من',
      'حول للمحفظه',
      'حول من الراتب',
      'حول من الماستر',
      'حول للماستر',
      'حول بين المحافظ',
      'نقل رصيد',
      'حول رصيد',
      'تحويل رصيد',
      'تحويل بين',
    ])) {
      final wallets = finance.activeWallets;
      if (wallets.length < 2) {
        return const AssistantResponse(
          message: '💳 تحتاج محفظتين على الأقل للتحويل بينهما!',
        );
      }
      final amount = _extractAmount(lower);
      Wallet? fromW, toW;
      for (final w in wallets) {
        final wName = _normalize(w.name);
        if (lower.contains('من $wName') ||
            lower.contains('من ${w.typeLabel}')) {
          fromW = w;
        }
        if (lower.contains('الي $wName') ||
            lower.contains('الى $wName') ||
            lower.contains('ل$wName') ||
            lower.contains('الي ${w.typeLabel}')) {
          toW = w;
        }
      }
      // Smart detect from/to
      if (fromW == null || toW == null) {
        if (_matches(lower, ['من الراتب'])) {
          fromW = wallets.firstWhere((w) => w.type == 'salary',
              orElse: () => wallets.first);
        }
        if (_matches(lower, ['من الماستر'])) {
          fromW = wallets.firstWhere((w) => w.type == 'mastercard',
              orElse: () => wallets.first);
        }
        if (_matches(lower, ['للمحفظه', 'الي المحفظه'])) {
          toW = wallets.firstWhere((w) => w.type == 'wallet',
              orElse: () => wallets.last);
        }
        if (_matches(lower, ['للماستر', 'الي الماستر'])) {
          toW = wallets.firstWhere((w) => w.type == 'mastercard',
              orElse: () => wallets.last);
        }
      }
      if (amount != null &&
          amount > 0 &&
          fromW != null &&
          toW != null &&
          fromW.id != toW.id) {
        return AssistantResponse(
          message: '✅ تم تحويل ${_fmt(amount, sym)}\n'
              '📤 من: ${fromW.name}\n📥 إلى: ${toW.name}',
          action: AssistantAction(
            type: AssistantActionType.transferWallet,
            data: {'fromId': fromW.id, 'toId': toW.id, 'amount': amount},
          ),
        );
      }
      final walletList = wallets.map((w) => '  ${w.icon} ${w.name}').join('\n');
      return AssistantResponse(
        message: '🔄 تحویل بین المحافظ\n\n'
            'المحافظ المتاحة:\n$walletList\n\n'
            'قل مثلاً: "حول 100 من الراتب للمحفظة"',
      );
    }

    // ── Add debt (record) ───────────────────────────────────────────────
    if (_matches(lower, [
      'سجل دين',
      'اضف دين',
      'دين جديد',
      'دين علي',
      'دين لي',
      'استلفت',
      'سلفت',
      'اقرضت',
      'اقرضني',
      'عليه دين',
      'عنده لي',
      'ابي اسجل دين',
      'سجل دين على',
      'سجل دين لي',
      'فلان مديون',
      'مديون لي',
      'انا مديون',
    ])) {
      final amount = _extractAmount(lower);
      // Detect type
      String debtType = 'i_owe';
      if (_matches(
          lower, ['دين لي', 'عنده لي', 'مديون لي', 'اقرضت', 'سلفت', 'عليه'])) {
        debtType = 'owed_to_me';
      }
      // Try to extract person name
      String? personName;
      final namePatterns = [
        RegExp(r'(?:على|عند|من|لـ?)\s+(\S+)'),
        RegExp(r'(?:اسم[هو]?)\s+(\S+)'),
      ];
      for (final p in namePatterns) {
        final m = p.firstMatch(lower);
        if (m != null) {
          final n = m.group(1)!.trim();
          if (n.length > 1 && !RegExp(r'^\d+$').hasMatch(n)) {
            personName = n;
            break;
          }
        }
      }
      if (amount != null && amount > 0 && personName != null) {
        return AssistantResponse(
          message: '✅ تم تسجيل دين:\n'
              '👤 $personName\n'
              '💰 ${_fmt(amount, sym)}\n'
              '📂 ${debtType == 'owed_to_me' ? 'دين لي' : 'دين عليّ'}\n\n'
              '💬 هل تريد شيء آخر؟',
          action: AssistantAction(
            type: AssistantActionType.addDebt,
            data: {
              'personName': personName,
              'amount': amount,
              'debtType': debtType
            },
          ),
        );
      }
      _pendingData.clear();
      _pendingData['debtType'] = debtType;
      if (personName != null) _pendingData['personName'] = personName;
      if (amount != null && amount > 0) _pendingData['amount'] = amount;
      _pendingActionType = AssistantActionType.addDebt;
      if (_pendingData.containsKey('amount')) {
        _convState = _ConvState.awaitingName;
        return const AssistantResponse(
          message: '📝 تسجيل دين جديد!\n\nما اسم الشخص؟ 👤',
        );
      }
      _convState = _ConvState.awaitingAmount;
      return const AssistantResponse(
        message: '📝 تسجيل دين جديد!\n\nكم المبلغ؟ 💰',
      );
    }

    // ── Pay debt ─────────────────────────────────────────────────────────
    if (_matches(lower, [
      'سداد دين',
      'سدد دين',
      'دفع دين',
      'سدد',
      'سداد',
      'رجع الدين',
      'رجعت الدين',
      'دفعت الدين',
      'سددت',
      'سددت دين',
    ])) {
      final debts = finance.activeDebts;
      if (debts.isEmpty) {
        return const AssistantResponse(
          message: '✅ لا توجد ديون نشطة! أنت بخير 🎉',
        );
      }
      final amount = _extractAmount(lower);
      // Try match person name
      Debt? targetDebt;
      for (final d in debts) {
        if (lower.contains(_normalize(d.personName))) {
          targetDebt = d;
          break;
        }
      }
      if (amount != null && amount > 0 && targetDebt != null) {
        return AssistantResponse(
          message:
              '✅ تم سداد ${_fmt(amount, sym)} من دين ${targetDebt.personName}\n'
              '📊 المتبقي: ${_fmt(targetDebt.remainingAmount - amount, sym)}',
          action: AssistantAction(
            type: AssistantActionType.payDebt,
            data: {'debtId': targetDebt.id, 'amount': amount},
          ),
        );
      }
      if (debts.length == 1 && amount != null && amount > 0) {
        return AssistantResponse(
          message:
              '✅ تم سداد ${_fmt(amount, sym)} من دين ${debts.first.personName}\n'
              '📊 المتبقي: ${_fmt(debts.first.remainingAmount - amount, sym)}',
          action: AssistantAction(
            type: AssistantActionType.payDebt,
            data: {'debtId': debts.first.id, 'amount': amount},
          ),
        );
      }
      final debtList = debts
          .take(5)
          .map((d) =>
              '  • ${d.personName}: ${_fmt(d.remainingAmount, sym)} (${d.typeLabel})')
          .join('\n');
      return AssistantResponse(
        message: '📋 الديون النشطة:\n$debtList\n\n'
            'قل: "سدد 50 لـ أحمد" أو افتح شاشة المحافظ للسداد.',
      );
    }

    // ── Debts summary ───────────────────────────────────────────────────
    if (_matches(lower, [
      'ديوني',
      'الديون',
      'كم عليه دين',
      'كم لي دين',
      'كم ديوني',
      'من مديونلي',
      'من مديوني',
      'من عنده لي',
    ])) {
      final debts = finance.activeDebts;
      if (debts.isEmpty) {
        return const AssistantResponse(
          message: '✅ لا توجد ديون مسجلة! الحمد لله 🎉',
        );
      }
      final owedToMe = finance.debtsOwedToMe;
      final iOwe = finance.debtsIOwe;
      final lines = <String>[];
      if (owedToMe.isNotEmpty) {
        lines.add('💚 ديون لي (${_fmt(finance.totalOwedToMe, sym)}):');
        for (final d in owedToMe.take(3)) {
          lines.add('  • ${d.personName}: ${_fmt(d.remainingAmount, sym)}');
        }
      }
      if (iOwe.isNotEmpty) {
        lines.add('❤️ ديون عليّ (${_fmt(finance.totalIOwe, sym)}):');
        for (final d in iOwe.take(3)) {
          lines.add('  • ${d.personName}: ${_fmt(d.remainingAmount, sym)}');
        }
      }
      return AssistantResponse(
        message: '📋 ملخص الديون:\n${lines.join('\n')}',
      );
    }

    // ── Daily voice report ──────────────────────────────────────────────
    if (_matches(lower, [
      'تقرير يومي صوتي',
      'ملخص يومي صوتي',
      'تقرير صوتي',
      'ملخص صوتي',
      'قلي ملخص',
      'اعطني تقرير',
      'اعطني ملخص',
      'تقرير كامل',
      'ملخص كامل',
      'ملخص شامل',
    ])) {
      final today = DateTime.now();
      final todayExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.day == today.day &&
              e.date.month == today.month &&
              e.date.year == today.year)
          .toList();
      final todayTotal = todayExpenses.fold(0.0, (s, e) => s + e.amount);
      final remaining = finance.remainingBalance;
      final walletTotal = finance.totalWalletBalance;
      final debtOwed = finance.totalOwedToMe;
      final debtIOwe = finance.totalIOwe;
      final daysLeft = DateTime(today.year, today.month + 1, 0).day - today.day;
      final dailyBudget = daysLeft > 0 ? remaining / daysLeft : 0.0;
      return AssistantResponse(
        message: '📋 التقرير اليومي الشامل:\n\n'
            '💰 الدخل الشهري: ${_fmt(finance.totalMonthlyIncome, sym)}\n'
            '💸 مصاريف اليوم: ${_fmt(todayTotal, sym)} (${todayExpenses.length} عملية)\n'
            '📊 مصاريف الشهر: ${_fmt(finance.totalCurrentMonthExpenses, sym)}\n'
            '✂️ الخصومات: ${_fmt(finance.totalMonthlyDeductions, sym)}\n'
            '💳 رصيد المحافظ: ${_fmt(walletTotal, sym)}\n'
            '🟢 ديون لي: ${_fmt(debtOwed, sym)}\n'
            '🔴 ديون عليّ: ${_fmt(debtIOwe, sym)}\n\n'
            '📈 المتبقي: **${_fmt(remaining, sym)}**\n'
            '📅 ميزانية يومية للأيام المتبقية ($daysLeft يوم): ${_fmt(dailyBudget > 0 ? dailyBudget : 0, sym)}',
      );
    }

    // ── Weekly summary ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'ملخص الاسبوع',
      'مصاريف الاسبوع',
      'كم صرفت هالاسبوع',
      'الاسبوع',
      'هالاسبوع',
      'ملخص اسبوعي',
      'تقرير اسبوعي',
      'مصاريف اسبوعيه',
    ])) {
      final now = DateTime.now();
      final weekStart = now.subtract(Duration(
          days: now.weekday - 6 > 0 ? now.weekday - 6 : now.weekday + 1));
      final weekExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.isAfter(weekStart.subtract(const Duration(days: 1))))
          .toList();
      final total = weekExpenses.fold(0.0, (s, e) => s + e.amount);
      if (weekExpenses.isEmpty) {
        return const AssistantResponse(
          message: '📅 لم تسجل أي مصاريف هذا الأسبوع! يوم توفير ممتاز 🎉',
        );
      }
      final catTotals = <String, double>{};
      for (final e in weekExpenses) {
        catTotals[e.category] = (catTotals[e.category] ?? 0) + e.amount;
      }
      final sorted = catTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final catLines = sorted
          .take(3)
          .map((e) => '  • ${e.key}: ${_fmt(e.value, sym)}')
          .join('\n');
      final dailyAvg = total / 7;
      return AssistantResponse(
        message: '📅 ملخص الأسبوع:\n'
            '💰 الإجمالي: ${_fmt(total, sym)}\n'
            '📝 ${weekExpenses.length} عملية\n'
            '📊 المعدل اليومي: ${_fmt(dailyAvg, sym)}\n\n'
            'أعلى الفئات:\n$catLines',
      );
    }

    // ── Day summary ─────────────────────────────────────────────────────
    if (_matches(lower, [
      'ملخص اليوم',
      'ملخص يومي',
      'تقرير اليوم',
      'كيف يومي',
      'مصاريف اليوم',
      'كم صرفت اليوم',
      'صرفت اليوم',
      'يومي',
    ])) {
      final today = DateTime.now();
      final todayExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.day == today.day &&
              e.date.month == today.month &&
              e.date.year == today.year)
          .toList();
      final todayTotal = todayExpenses.fold(0.0, (s, e) => s + e.amount);
      final limit = settings.dailySpendingLimit;
      if (todayExpenses.isEmpty) {
        return const AssistantResponse(
          message: '📅 لم تسجل أي مصاريف اليوم!\n\n'
              'يوم توفير ممتاز 🎉\n'
              'هل تريد إضافة مصروف؟ قل "أضف مصروف"',
        );
      }
      final lines = todayExpenses
          .take(5)
          .map((e) => '  • ${e.title} – ${_fmt(e.amount, sym)}')
          .join('\n');
      final limitNote = limit > 0
          ? '\n${todayTotal > limit ? '⚠️ تجاوزت' : '✅ ضمن'} الحد اليومي: ${_fmt(limit, sym)}'
          : '';
      return AssistantResponse(
        message: '📅 ملخص مصاريف اليوم:\n'
            '💰 الإجمالي: ${_fmt(todayTotal, sym)}\n'
            '📝 ${todayExpenses.length} عملية:\n$lines$limitNote',
      );
    }

    // ── About / Who am I ──────────────────────────────────────────────────
    if (_matches(lower, [
      'من انت',
      'مين انت',
      'عرفني عن نفسك',
      'تعريف',
      'انت مين',
      'شنو انت',
      'مين سواك',
      'من صنعك',
      'مين عملك',
      'ماذا انت',
      'انت ايش',
      'انت شنو',
      'وش انت',
      'شو انت',
      'مين صممك',
      'من طورك',
      'اسمك',
      'ما اسمك',
      'ماذا اسمك',
      'شو اسمك',
      'وش اسمك',
      'شنو اسمك',
      'كيف اسمك',
      'لمن انت',
      'تبع مين انت',
      'عرف نفسك',
    ])) {
      return const AssistantResponse(
        message: '🤖 أنا مساعد فلوسك الذكي!\n\n'
            'أنا مساعد مالي ذكي مدمج في تطبيق فلوسك.\n'
            'أستطيع فهم أكثر من 5000 أمر باللغة العربية\n'
            'بمختلف اللهجات: العراقية، المصرية، الخليجية، الشامية وأكثر!\n\n'
            '🎤 يمكنك التحدث معي صوتياً أو كتابياً\n'
            '💡 قل "مساعدة" لعرض كل ما أستطيع فعله',
      );
    }

    // ── Joke / Fun ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'نكته',
      'ضحكني',
      'نكته ماليه',
      'مزح',
      'سوالف',
      'شي مضحك',
      'طرفه',
      'فكاهه',
      'مرح',
      'هزار',
      'قولي نكته',
      'عطني نكته',
      'مزحه',
      'شي يضحك',
      'دعابه',
      'نكت',
    ])) {
      final jokes = [
        '😄 واحد بخيل راح للبنك قال: أبي أفتح حساب توفير. قالوا له: كم تبي تودع؟ قال: ولا ريال، بس أبي أحس إني أدخر!',
        '😂 واحد سأل صاحبه: تدري وش معنى التضخم؟ قال: يعني الشيء اللي كنت تشتريه بألف، الحين تشتريه بألفين، وبعد شهر ما تقدر تشتريه!',
        '🤣 واحد قال لمحاسب: أبي أوفر فلوس. قال: بسيطة، لا تصرف! قال: والأكل؟ قال: هذا اسمه استثمار في الصحة!',
        '😆 محاسب سأل زميله: ليش دايم تبتسم؟ قال: لأني أشتغل في ميزانيات الحكومة، دايماً متوازنة على الورق!',
        '😁 واحد فتح تطبيق مالي وشاف رصيده. قال: أخيراً فهمت معنى "الصفر المطلق" في الفيزياء!',
        '🤭 بخيل قال: أفضل نصيحة مالية سمعتها هي "ادخر واستثمر". فبدأ يدخر نصائح مالية بدل الفلوس!',
        '😃 واحد قال: أنا ما عندي مشكلة مالية، عندي مشكلة في نهاية الشهر فقط... اللي هي كل يوم!',
        '😹 سألوا مبرمج: وش أحسن لغة برمجة؟ قال: اللغة اللي تخلي رصيدك البنكي يرتفع!',
      ];
      return AssistantResponse(message: jokes[_random.nextInt(jokes.length)]);
    }

    // ── Time / Date ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'كم الساعه',
      'الساعه كم',
      'اي ساعه',
      'الوقت',
      'كم الوقت',
      'اي يوم',
      'التاريخ',
      'تاريخ اليوم',
      'كم التاريخ',
      'اليوم كم',
      'ماذا اليوم',
      'اي تاريخ',
      'اي يوم اليوم',
      'وش اليوم',
      'شو اليوم',
      'شنو اليوم',
      'اي شهر',
    ])) {
      final now = DateTime.now();
      final days = [
        'الأحد',
        'الإثنين',
        'الثلاثاء',
        'الأربعاء',
        'الخميس',
        'الجمعة',
        'السبت'
      ];
      final months = [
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
      final weekDay = days[now.weekday % 7];
      return AssistantResponse(
        message:
            '📅 اليوم: $weekDay ${now.day} ${months[now.month - 1]} ${now.year}\n'
            '⏰ الساعة: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}\n\n'
            '💡 هل تريد معرفة مصاريفك اليوم؟ قل "ملخص اليوم"',
      );
    }

    // ── Challenge / No-Spend ──────────────────────────────────────────────
    if (_matches(lower, [
      'تحدي',
      'تحدي المصاريف',
      'يوم بدون صرف',
      'تحدي التوفير',
      'نو سبيند',
      'تحدي بدون مصاريف',
      'سلسله التوفير',
      'تحدي لا صرف',
      'لا مصاريف',
      'تحدي الادخار',
      'تحدي مالي',
      'تعال نتحدي',
      'ابي تحدي',
      'بدي تحدي',
      'عاوز تحدي',
      'شالنج',
      'يوم اقتصاد',
      'يوم توفير',
    ])) {
      final today = DateTime.now();
      final todayExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.day == today.day &&
              e.date.month == today.month &&
              e.date.year == today.year)
          .toList();
      final streak = todayExpenses.isEmpty ? 1 : 0;
      return AssistantResponse(
        message: streak > 0
            ? '🏆 ممتاز! لم تسجل أي مصاريف اليوم!\n\n'
                'استمر في التحدي وحاول الوصول لـ 7 أيام متواصلة بدون مصاريف!\n\n'
                '💡 تذكر: كل ريال توفره اليوم هو استثمار في مستقبلك!'
            : '💪 تحدي عدم الإنفاق!\n\n'
                'صرفت اليوم ${todayExpenses.length} عمليات.\n'
                'حاول غداً ألا تسجل أي مصاريف!\n\n'
                '🎯 الهدف: يوم كامل بدون صرف أي فلوس!',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 0}),
      );
    }

    // ── Search expenses ────────────────────────────────────────────────
    if (_matches(lower, [
      'ابحث',
      'بحث',
      'دور على',
      'ابحث عن',
      'فتش',
      'دور',
      'بحث عن مصروف',
      'ابحث مصروف',
      'اين صرفت على',
      'هل صرفت على',
      'هل اشتريت',
      'ابحث في المصاريف',
      'فتش عن',
      'دور علي',
      'لقيلي',
      'جيبلي',
      'طلعلي',
    ])) {
      final keyword = lower
          .replaceAll(
              RegExp(
                  r'ابحث عن|ابحث|بحث|دور على|دور|فتش عن|فتش|طلعلي|جيبلي|لقيلي'),
              '')
          .trim();
      if (keyword.isEmpty) {
        return const AssistantResponse(
          message: '🔍 عن ماذا تريد البحث؟\n\n'
              'قل مثلاً: "ابحث عن طعام" أو "هل اشتريت ملابس"',
        );
      }
      final results = finance.currentMonthExpenses
          .where((e) =>
              _normalize(e.title).contains(_normalize(keyword)) ||
              _normalize(e.category).contains(_normalize(keyword)))
          .take(5)
          .toList();
      if (results.isEmpty) {
        return AssistantResponse(
          message: '🔍 لم أجد مصاريف تتطابق مع "$keyword" هذا الشهر.',
        );
      }
      final lines = results
          .map((e) => '  • ${e.title} – ${_fmt(e.amount, sym)} (${e.category})')
          .join('\n');
      return AssistantResponse(
        message: '🔍 نتائج البحث عن "$keyword":\n$lines',
      );
    }

    // ── Export / Backup data ──────────────────────────────────────────────
    if (_matches(lower, [
      'تصدير',
      'صدر البيانات',
      'نسخه احتياطيه',
      'باك اب',
      'تصدير البيانات',
      'حفظ البيانات',
      'نسخ البيانات',
      'انشاء نسخه',
      'اعمل نسخه',
      'حمل البيانات',
      'تنزيل البيانات',
      'تصدير مصاريف',
      'صدر المصاريف',
      'اكسل',
      'ملف اكسل',
      'تقرير اكسل',
      'ارسل تقرير',
      'شارك التقرير',
      'ملف التقرير',
    ])) {
      return const AssistantResponse(
        message: '📤 تصدير البيانات:\n\n'
            'يمكنك تصدير بياناتك من:\n'
            '📊 شاشة التقارير > زر التصدير\n\n'
            'تتوفر فيها:\n'
            '• تصدير المصاريف كملف\n'
            '• مشاركة التقرير\n'
            '• نسخة احتياطية',
        action: AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 4}),
      );
    }

    // ── Recurring expenses info ──────────────────────────────────────────
    if (_matches(lower, [
      'مصاريف متكرره',
      'المصاريف المتكرره',
      'المتكرر',
      'المتكرره',
      'مصاريف ثابته',
      'المصاريف الثابته',
      'فواتير شهريه',
      'فاتوره شهريه',
      'الاشتراكات',
      'اشتراكاتي',
      'الاقساط الشهريه',
      'كم الاقساط',
      'كم اشتراكاتي',
      'مصروف متكرر',
      'اقساط شهريه',
      'دفعات شهريه',
      'التزاماتي الشهريه',
    ])) {
      final deductions = finance.deductions;
      if (deductions.isEmpty) {
        return const AssistantResponse(
          message: '🔄 لا توجد مصاريف متكررة أو استقطاعات مسجلة.\n'
              'أضف استقطاعاً بقول: "أضف استقطاع"',
        );
      }
      final lines = deductions
          .take(5)
          .map((d) => '  • ${d.name}: ${_fmt(d.amount, sym)} (${d.category})')
          .join('\n');
      return AssistantResponse(
        message: '🔄 المصاريف المتكررة والاستقطاعات:\n$lines\n\n'
            '💰 الإجمالي: ${_fmt(finance.totalMonthlyDeductions, sym)} شهرياً',
        action: const AssistantAction(
            type: AssistantActionType.navigate, data: {'tab': 3}),
      );
    }

    // ── Delete income ──────────────────────────────────────────────────
    if (_matches(lower, [
      'احذف دخل',
      'امسح دخل',
      'الغ دخل',
      'حذف مصدر دخل',
      'امسح مصدر دخل',
      'الغ مصدر دخل',
      'شيل الدخل',
      'حذف الدخل',
      'امسح الدخل',
      'الغ الراتب',
      'احذف الراتب',
      'شيل الراتب',
      'حذف دخل',
      'احذف مصدر',
      'شيل مصدر الدخل',
    ])) {
      final sources = finance.activeIncomeSources;
      if (sources.isEmpty) {
        return const AssistantResponse(
          message: '❌ لا توجد مصادر دخل لحذفها.',
        );
      }
      final last = sources.first;
      return AssistantResponse(
        message: '🗑️ تم حذف آخر مصدر دخل:\n'
            '📝 ${last.name}\n'
            '💰 ${_fmt(last.amount, sym)}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.deleteIncome,
          data: {'id': last.id},
        ),
      );
    }

    // ── Delete deduction ──────────────────────────────────────────────
    if (_matches(lower, [
      'احذف استقطاع',
      'امسح استقطاع',
      'الغ استقطاع',
      'حذف خصم',
      'امسح خصم',
      'الغ خصم',
      'شيل الاستقطاع',
      'حذف الاستقطاع',
      'امسح الاستقطاع',
      'الغ الخصم',
      'احذف الخصم',
      'شيل الخصم',
      'حذف الاستقطاع',
      'حذف استقطاع',
      'شيل القسط',
      'احذف القسط',
    ])) {
      final deds = finance.deductions;
      if (deds.isEmpty) {
        return const AssistantResponse(
          message: '❌ لا توجد استقطاعات لحذفها.',
        );
      }
      final last = deds.first;
      return AssistantResponse(
        message: '🗑️ تم حذف آخر استقطاع:\n'
            '📝 ${last.name}\n'
            '💰 ${_fmt(last.amount, sym)}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.deleteDeduction,
          data: {'id': last.id},
        ),
      );
    }

    // ── Settle debt fully ──────────────────────────────────────────────
    if (_matches(lower, [
      'خلص الدين',
      'سوي الدين',
      'انهي الدين',
      'الغ الدين',
      'تسويه الدين',
      'تسويه كامله',
      'سداد كامل',
      'سدد كامل',
      'خلصت الدين',
      'سددت كل الدين',
      'الدين انتهي',
      'دين خلص',
      'رجعت كل الدين',
      'سددت الكل',
    ])) {
      final debts = finance.activeDebts;
      if (debts.isEmpty) {
        return const AssistantResponse(
          message: '✅ لا توجد ديون نشطة! أنت بخير 🎉',
        );
      }
      // Try to match person name
      Debt? targetDebt;
      for (final d in debts) {
        if (lower.contains(_normalize(d.personName))) {
          targetDebt = d;
          break;
        }
      }
      targetDebt ??= debts.first;
      return AssistantResponse(
        message: '✅ تم تسوية الدين بالكامل!\n'
            '👤 ${targetDebt.personName}\n'
            '💰 ${_fmt(targetDebt.amount, sym)}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.settleDebt,
          data: {'debtId': targetDebt.id},
        ),
      );
    }

    // ── Add savings goal ──────────────────────────────────────────────
    if (_matches(lower, [
      'اضف هدف',
      'هدف جديد',
      'سجل هدف',
      'ابي اوفر',
      'ابي ادخر',
      'ابي اضيف هدف',
      'اريد هدف جديد',
      'خطط للتوفير',
      'انشاء هدف',
      'هدف ادخار جديد',
      'هدف توفير جديد',
      'اضف هدف ادخار',
      'بدي اوفر',
      'عايز اوفر',
      'حط هدف',
      'ضيف هدف',
      'ابي اجمع فلوس',
      'بدي اجمع',
      'عايز اجمع فلوس',
      'اضف حصاله',
      'حصاله جديده',
      'خطه ادخار',
    ])) {
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addGoal;
      _convState = _ConvState.awaitingName;
      return const AssistantResponse(
        message: '🎯 إنشاء هدف ادخار جديد!\n\n'
            'ما اسم هذا الهدف؟\n'
            'مثل: سيارة، سفر، جوال، طوارئ\n\n'
            '(قل "إلغاء" للتراجع)',
      );
    }

    // ── Withdraw from goal ──────────────────────────────────────────────
    if (_matches(lower, [
      'اسحب من الهدف',
      'سحب من الهدف',
      'خذ من الادخار',
      'سحب من التوفير',
      'اسحب ادخار',
      'سحب من الحصاله',
      'خذ من الحصاله',
      'اسحب من المدخر',
      'نقص من الهدف',
    ])) {
      final goals = finance.activeGoals;
      if (goals.isEmpty) {
        return const AssistantResponse(
          message: '🎯 لا توجد أهداف ادخار نشطة لسحب منها.',
        );
      }
      final amount = _extractAmount(lower);
      if (amount != null && amount > 0 && goals.length == 1) {
        return AssistantResponse(
          message: '✅ تم سحب ${_fmt(amount, sym)} من هدف "${goals.first.name}"',
          action: AssistantAction(
            type: AssistantActionType.withdrawFromGoal,
            data: {'id': goals.first.id, 'amount': amount},
          ),
        );
      }
      _pendingData.clear();
      _pendingActionType = AssistantActionType.withdrawFromGoal;
      _convState = _ConvState.awaitingAmount;
      return const AssistantResponse(
        message: '🎯 سحب من هدف الادخار\n\nكم تريد سحب؟ 💰',
      );
    }

    // ── Add budget ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'حدد ميزانيه',
      'ضع حد',
      'سقف المصاريف',
      'حد الصرف',
      'اضف ميزانيه',
      'حدد سقف',
      'ميزانيه جديده',
      'اضف بدجت',
      'حدد حد',
      'ابي احدد ميزانيه',
      'حط ميزانيه',
      'ضع ميزانيه',
      'سقف شهري',
      'حد شهري',
      'ميزانيه لفئه',
      'ضع سقف',
      'حد الانفاق',
      'سقف الانفاق',
      'تحديد الميزانيه',
    ])) {
      _pendingData.clear();
      _pendingActionType = AssistantActionType.addBudget;
      _convState = _ConvState.awaitingCategory;
      return const AssistantResponse(
        message: '💼 تحديد ميزانية جديدة!\n\n'
            'لأي فئة تريد تحديد الميزانية؟\n'
            '🍔 طعام  •  🚗 مواصلات  •  🏥 صحة\n'
            '🛍️ تسوق  •  🎬 ترفيه  •  🏠 مسكن\n'
            '📚 تعليم  •  📱 اتصالات  •  💸 أخرى\n\n'
            '(قل اسم الفئة)',
      );
    }

    // ── Calendar queries ──────────────────────────────────────────────
    if (_matches(lower, [
      'مصاريف يوم',
      'ماذا صرفت يوم',
      'معاملات يوم',
      'تقويم',
      'التقويم',
      'جدول المصاريف',
      'روزنامه',
      'تقويم المصاريف',
      'مصاريف الامس',
      'كم صرفت امس',
      'امس صرفت كم',
      'مصاريف يوم امس',
      'وش صرفت امس',
      'شو صرفت امس',
    ])) {
      // Check if asking about yesterday
      final isYesterday = _matches(lower, ['امس', 'البارحه', 'الامس', 'مبارح']);
      final targetDate = isYesterday
          ? DateTime.now().subtract(const Duration(days: 1))
          : DateTime.now();
      final dayExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.day == targetDate.day &&
              e.date.month == targetDate.month &&
              e.date.year == targetDate.year)
          .toList();
      final dayLabel = isYesterday ? 'أمس' : 'اليوم';
      if (dayExpenses.isEmpty) {
        return AssistantResponse(
          message: '📅 لم تسجل أي مصاريف $dayLabel! 🎉',
        );
      }
      final total = dayExpenses.fold(0.0, (s, e) => s + e.amount);
      final lines = dayExpenses
          .take(5)
          .map((e) => '  • ${e.title} – ${_fmt(e.amount, sym)}')
          .join('\n');
      return AssistantResponse(
        message: '📅 مصاريف $dayLabel:\n'
            '💰 الإجمالي: ${_fmt(total, sym)}\n'
            '📝 ${dayExpenses.length} عملية:\n$lines',
      );
    }

    // ── Settings info ──────────────────────────────────────────────────
    if (_matches(lower, [
      'الاعدادات',
      'اعدادات',
      'اعدادات التطبيق',
      'تغيير الاعدادات',
      'خيارات',
      'خيارات التطبيق',
      'تعديل الاعدادات',
      'ضبط',
      'ضبط التطبيق',
      'كيف اغير',
      'كيف اعدل',
    ])) {
      return const AssistantResponse(
        message: '⚙️ إعدادات التطبيق:\n\n'
            'يمكنك ضبط التالي من شاشة الإعدادات:\n'
            '🎨 الوضع الداكن/الفاتح\n'
            '💱 تغيير العملة\n'
            '📊 الحد اليومي للمصروفات\n'
            '🔔 التنبيهات والإشعارات\n'
            '🗄️ النسخ الاحتياطي\n\n'
            'اسحب القائمة الجانبية للوصول للإعدادات.',
      );
    }

    // ── Prediction / Forecast ──────────────────────────────────────────
    if (_matches(lower, [
      'توقع',
      'تنبؤ',
      'توقع المصاريف',
      'كم بصرف',
      'كم راح اصرف',
      'توقعات',
      'هل بكفيني',
      'يكفيني',
      'هل يكفي',
      'راح يكفي',
      'هل بكفي',
      'هل الفلوس تكفي',
      'راح تكفي الفلوس',
      'كم بيكفيني',
      'متي تخلص فلوسي',
    ])) {
      final remaining = finance.remainingBalance;
      final dayOfMonth = DateTime.now().day;
      final daysInMonth =
          DateTime(DateTime.now().year, DateTime.now().month + 1, 0).day;
      final daysLeft = daysInMonth - dayOfMonth;
      final totalExpenses = finance.totalCurrentMonthExpenses;
      final dailyAvg = dayOfMonth > 0 ? totalExpenses / dayOfMonth : 0.0;
      final predictedTotal = dailyAvg * daysInMonth;
      final predictedRemaining = finance.netIncome - predictedTotal;
      final budget = daysLeft > 0 ? remaining / daysLeft : 0.0;
      return AssistantResponse(
        message: '🔮 التوقعات المالية:\n\n'
            '📊 معدل إنفاقك اليومي: ${_fmt(dailyAvg, sym)}\n'
            '📈 المتوقع نهاية الشهر: ${_fmt(predictedTotal, sym)}\n'
            '${predictedRemaining >= 0 ? '✅' : '⚠️'} المتبقي المتوقع: ${_fmt(predictedRemaining, sym)}\n\n'
            '💡 الميزانية اليومية المتاحة ($daysLeft يوم): ${_fmt(budget > 0 ? budget : 0, sym)}',
      );
    }

    // ── Category-specific query ──────────────────────────────────────────
    if (_matches(lower, [
      'كم صرفت على',
      'مصاريف فئه',
      'كم صرفت طعام',
      'كم صرفت مواصلات',
      'كم صرفت تسوق',
      'كم صرفت ترفيه',
      'كم صرفت صحه',
      'كم الطعام',
      'كم المواصلات',
      'كم التسوق',
      'كم الترفيه',
      'مصاريف الطعام',
      'مصاريف المواصلات',
      'مصاريف التسوق',
      'كم مصاريف الاكل',
      'كم صرفت اكل',
      'كم صرفت تلفون',
    ])) {
      final cat = _matchCategory(lower);
      final spent = finance.getSpentForCategory(cat);
      final budget = finance.getBudgetForCategory(cat);
      final budgetNote = budget != null && budget.amount > 0
          ? '\n📊 الميزانية: ${_fmt(budget.amount, sym)} (${(spent / budget.amount * 100).toStringAsFixed(0)}% مستخدم)'
          : '';
      return AssistantResponse(
        message: '📊 مصاريف فئة "$cat" هذا الشهر:\n'
            '💰 ${_fmt(spent, sym)}$budgetNote',
      );
    }

    // ── Good morning/evening report ──────────────────────────────────────
    if (_matches(lower, [
      'صباح الخير ابي تقرير',
      'صباحي',
      'تقرير الصباح',
      'ملخص الصباح',
      'مساء الخير ابي تقرير',
      'مسائي',
      'تقرير المساء',
      'ملخص المساء',
      'بداية اليوم',
      'نهايه اليوم',
      'ابدا يومي',
    ])) {
      final hour = DateTime.now().hour;
      final greeting = hour < 12 ? '☀️ صباح الخير' : '🌙 مساء الخير';
      final remaining = finance.remainingBalance;
      final today = DateTime.now();
      final todayExpenses = finance.currentMonthExpenses
          .where((e) =>
              e.date.day == today.day &&
              e.date.month == today.month &&
              e.date.year == today.year)
          .toList();
      final todayTotal = todayExpenses.fold(0.0, (s, e) => s + e.amount);
      final daysLeft = DateTime(today.year, today.month + 1, 0).day - today.day;
      final dailyBudget = daysLeft > 0 ? remaining / daysLeft : 0.0;
      return AssistantResponse(
        message: '$greeting! إليك ملخصك:\n\n'
            '💰 الرصيد المتبقي: ${_fmt(remaining, sym)}\n'
            '💸 مصاريف اليوم: ${_fmt(todayTotal, sym)}\n'
            '📅 الميزانية اليومية ($daysLeft يوم): ${_fmt(dailyBudget > 0 ? dailyBudget : 0, sym)}\n\n'
            '${remaining < 0 ? '⚠️ تنبيه: رصيدك سالب!' : '✅ يومك المالي يبدو جيداً!'}',
      );
    }

    // ── Goodbye ──────────────────────────────────────────────────────────
    if (_matches(lower, [
      'وداعا',
      'باي',
      'مع السلامه',
      'في امان الله',
      'يلا باي',
      'خلاص شكرا',
      'كفايه',
      'كفي',
      'بس خلاص',
      'يكفي',
      'يلا مع السلامه',
      'الله يحفظك',
      'اللقاء',
      'الي اللقاء',
      'سلام',
      'تصبح على خير',
      'توصل بالسلامه',
    ])) {
      return const AssistantResponse(
        message: '👋 وداعاً! سعدت بمساعدتك.\n\n'
            'تذكر دائماً تسجيل مصاريفك أولاً بأول!\n'
            '💙 مساعد فلوسك دائماً هنا لمساعدتك.',
      );
    }

    // ── Compliment ──────────────────────────────────────────────────────
    if (_matches(lower, [
      'ذكي',
      'شاطر',
      'حلو',
      'ممتاز',
      'عبقري',
      'رائع',
      'انت ذكي',
      'انت شاطر',
      'انت حلو',
      'انت ممتاز',
      'احبك',
      'يسلمو ايديك',
      'انت الافضل',
    ])) {
      final replies = [
        '😊 شكراً على كلامك الحلو! أحاول دائماً أكون مفيد لك.',
        '🌟 أحمرّت خدودي الرقمية! شكراً! كيف أساعدك؟',
        '💙 أنت الأحلى! خلينا نكمل ونحسن وضعك المالي!',
        '🤖 الشاطر اللي يستخدم فلوسك! أنا مجرد مساعد.',
      ];
      return AssistantResponse(
          message: replies[_random.nextInt(replies.length)]);
    }

    // ── Expense by amount range ────────────────────────────────────────
    if (_matches(lower, [
      'اكبر مصروف',
      'اعلي مصروف',
      'اغلي مصروف',
      'اصغر مصروف',
      'اقل مصروف',
      'ارخص مصروف',
      'اغلي شي اشتريته',
      'اكثر مبلغ صرفته',
      'اعلي مبلغ',
      'اقل مبلغ',
      'اكبر عمليه',
      'اصغر عمليه',
    ])) {
      final expenses = finance.currentMonthExpenses;
      if (expenses.isEmpty) {
        return const AssistantResponse(
          message: 'لا توجد مصاريف مسجلة هذا الشهر.',
        );
      }
      final sorted = List.of(expenses)
        ..sort((a, b) => b.amount.compareTo(a.amount));
      final isHighest = _matches(lower, ['اكبر', 'اعلي', 'اغلي', 'اكثر']);
      final target = isHighest ? sorted.first : sorted.last;
      final label = isHighest ? 'أعلى' : 'أقل';
      return AssistantResponse(
        message: '📊 $label مصروف هذا الشهر:\n'
            '📝 ${target.title}\n'
            '💰 ${_fmt(target.amount, sym)}\n'
            '📂 ${target.category}\n'
            '📅 ${target.date.day}/${target.date.month}',
      );
    }

    // ── Count transactions ──────────────────────────────────────────────
    if (_matches(lower, [
      'كم عمليه',
      'عدد العمليات',
      'عدد المصاريف',
      'كم مصروف سجلت',
      'كم عمليه سجلت',
      'كم عمليه هالشهر',
      'عدد',
      'كم مره صرفت',
      'عدد المعاملات',
      'كم معامله',
    ])) {
      final count = finance.currentMonthExpenses.length;
      final incomeCount = finance.activeIncomeSources.length;
      final dedCount = finance.deductions.length;
      return AssistantResponse(
        message: '📊 إحصائيات العمليات:\n'
            '💸 $count عملية مصاريف هذا الشهر\n'
            '💰 $incomeCount مصادر دخل نشطة\n'
            '✂️ $dedCount استقطاعات مسجلة',
      );
    }

    // ── Spending pace ──────────────────────────────────────────────────
    if (_matches(lower, [
      'سرعه الانفاق',
      'وتيره الصرف',
      'معدل الشهر',
      'كيف الوتيره',
      'هل اصرف كثير',
      'هل مصاريفي كثيره',
      'هل اسرف',
      'هل انا مسرف',
    ])) {
      final income = finance.totalMonthlyIncome;
      final expenses = finance.totalCurrentMonthExpenses;
      final dayOfMonth = DateTime.now().day;
      final daysInMonth =
          DateTime(DateTime.now().year, DateTime.now().month + 1, 0).day;
      final expectedPct = dayOfMonth / daysInMonth * 100;
      final actualPct = income > 0 ? expenses / income * 100 : 0.0;
      final status = actualPct > expectedPct + 10
          ? '⚠️ إنفاقك أسرع من المتوقع! حاول تهدئة الوتيرة.'
          : actualPct < expectedPct - 10
              ? '✅ ممتاز! إنفاقك أقل من المتوقع. استمر هكذا!'
              : '👍 إنفاقك ضمن المعدل الطبيعي.';
      return AssistantResponse(
        message: '📈 وتيرة الإنفاق:\n\n'
            '📅 مضى ${expectedPct.toStringAsFixed(0)}% من الشهر\n'
            '💸 أنفقت ${actualPct.toStringAsFixed(0)}% من الدخل\n\n'
            '$status',
      );
    }

    // ── Smart Fallback ──────────────────────────────────────────────────
    // If input contains a number, assume it's an expense and ask for category
    final possibleAmount = _extractAmount(lower);
    if (possibleAmount != null && possibleAmount > 0) {
      _pendingActionType = AssistantActionType.addExpense;
      final cat = _matchCategory(lower);
      if (cat != 'أخرى') {
        _pendingData['amount'] = possibleAmount;
        _pendingData['category'] = cat;
        _pendingData['title'] = cat;
        return _executeFromPending(finance, sym);
      }
      _pendingData['amount'] = possibleAmount;
      _convState = _ConvState.awaitingCategory;
      return AssistantResponse(
        message: '💰 فهمت المبلغ: ${_fmt(possibleAmount, sym)}\n\n'
            'ما فئة هذا المصروف؟\n'
            '🍔 طعام  •  🚗 مواصلات  •  🏥 صحة\n'
            '🛍️ تسوق  •  🎬 ترفيه  •  🏠 مسكن\n'
            '📚 تعليم  •  📱 اتصالات  •  💸 أخرى',
      );
    }

    return const AssistantResponse(
      message: '🤖 لم أتعرف على الأمر بدقة.\n\n'
          'جرب أحد هذه الأوامر:\n'
          '💰 "كم رصيدي" أو "مصاريفي"\n'
          '➕ "أضف مصروف" أو "أضف دخل" أو "أضف استقطاع"\n'
          '📊 "تقارير" أو "صحتي المالية"\n'
          '🎯 "أهدافي" أو "نصيحة مالية"\n'
          '📱 "شحن 50" أو "ملخص اليوم"\n\n'
          'أو قل "مساعدة" لعرض كل الأوامر المتاحة. 💬',
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Smart Financial Tips
  // ──────────────────────────────────────────────────────────────────────────

  String _getSmartTip(FinanceProvider finance, String sym) {
    final tips = <String>[];
    final income = finance.totalMonthlyIncome;
    final expenses = finance.totalCurrentMonthExpenses;
    final remaining = finance.remainingBalance;
    final dayOfMonth = DateTime.now().day;
    final daysInMonth =
        DateTime(DateTime.now().year, DateTime.now().month + 1, 0).day;

    // Contextual tips based on financial data
    if (expenses > income * 0.9 && dayOfMonth < daysInMonth * 0.7) {
      tips.add(
          '🚨 أنفقت ${(expenses / income * 100).toStringAsFixed(0)}% من دخلك '
          'ولم يمضِ إلا ${(dayOfMonth / daysInMonth * 100).toStringAsFixed(0)}% من الشهر!\n'
          '💡 حاول تأجيل المشتريات غير الضرورية.');
    }

    if (finance.activeGoals.isNotEmpty) {
      final completed = finance.completedGoals.length;
      tips.add('🎯 لديك ${finance.activeGoals.length} هدف ادخار نشط'
          '${completed > 0 ? ' وأكملت $completed أهداف! 🏆' : '.'}\n'
          '💡 حاول تخصيص مبلغ ثابت شهرياً لأهدافك.');
    }

    if (remaining > income * 0.3) {
      tips.add('✨ أداء ممتاز! لديك ${_fmt(remaining, sym)} متبقي.\n'
          '💡 فكر في ادخار الفائض في هدف توفير أو استثمار.');
    }

    final top = finance.topExpenseCategories;
    if (top.isNotEmpty && income > 0) {
      final topCat = top.first;
      final ratio = topCat.value / income * 100;
      if (ratio > 30) {
        tips.add(
            '📊 فئة "${topCat.key}" تستهلك ${ratio.toStringAsFixed(0)}% من دخلك.\n'
            '💡 حاول وضع ميزانية محددة لهذه الفئة.');
      }
    }

    // Generic tips
    tips.addAll([
      '💡 قاعدة 50/30/20:\n'
          '50% للاحتياجات، 30% للرغبات، 20% للادخار.\n'
          'حاول تطبيقها على دخلك الشهري.',
      '💡 سجّل مصاريفك أولاً بأول!\n'
          'التأخير في التسجيل يؤدي لنسيان المصاريف الصغيرة.',
      '💡 راجع اشتراكاتك الشهرية بانتظام.\n'
          'قد تجد خدمات لم تعد تستخدمها ويمكن إلغاؤها.',
      '💡 حدد سقفاً يومياً للمصروفات.\n'
          'هذا يساعدك على التحكم بالإنفاق بشكل أفضل.',
      '💡 قبل أي عملية شراء، اسأل نفسك:\n'
          'هل أحتاجه فعلاً أم أريده فقط؟ 🤔',
    ]);

    return tips[_random.nextInt(tips.length)];
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Financial Health Score
  // ──────────────────────────────────────────────────────────────────────────

  String _getFinancialHealth(FinanceProvider finance, String sym) {
    int score = 100;
    final notes = <String>[];
    final income = finance.totalMonthlyIncome;
    final expenses = finance.totalCurrentMonthExpenses;
    final deductions = finance.totalMonthlyDeductions;
    final remaining = finance.remainingBalance;

    // Check expense ratio
    if (income > 0) {
      final expRatio = expenses / income;
      if (expRatio > 1.0) {
        score -= 40;
        notes.add('🔴 مصاريفك تجاوزت دخلك!');
      } else if (expRatio > 0.8) {
        score -= 20;
        notes.add('🟡 مصاريفك مرتفعة (أكثر من 80% من الدخل)');
      } else if (expRatio < 0.5) {
        notes.add('🟢 مصاريفك ممتازة (أقل من 50% من الدخل)');
      }
    } else {
      score -= 30;
      notes.add('🔴 لم تسجل أي مصادر دخل');
    }

    // Check savings goals
    if (finance.activeGoals.isEmpty) {
      score -= 10;
      notes.add('🟡 لا توجد أهداف ادخار');
    } else {
      notes.add('🟢 لديك ${finance.activeGoals.length} أهداف ادخار نشطة');
    }

    // Check budget setup
    if (finance.budgets.isEmpty) {
      score -= 10;
      notes.add('🟡 لم تحدد ميزانيات للفئات');
    }

    // Check deductions ratio
    if (income > 0 && deductions / income > 0.5) {
      score -= 10;
      notes.add('🟡 خصوماتك تتجاوز 50% من الدخل');
    }

    score = score.clamp(0, 100);
    final emoji = score >= 80
        ? '🌟'
        : score >= 60
            ? '👍'
            : score >= 40
                ? '⚠️'
                : '🚨';
    final label = score >= 80
        ? 'ممتاز'
        : score >= 60
            ? 'جيد'
            : score >= 40
                ? 'يحتاج تحسين'
                : 'بحاجة للانتباه';

    return '$emoji صحتك المالية: **$score/100** ($label)\n\n'
        '${notes.join('\n')}\n\n'
        'المتبقي: ${_fmt(remaining, sym)}';
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Helpers
  // ──────────────────────────────────────────────────────────────────────────

  /// Arabic word stemming for better fuzzy matching.
  static String _stem(String word) {
    if (word.length <= 2) return word;
    // Remove definite article
    if (word.startsWith('ال') && word.length > 4) word = word.substring(2);
    // Remove common suffixes
    for (final suffix in [
      'ات',
      'ين',
      'ون',
      'يه',
      'هم',
      'نا',
      'كم',
      'ها',
      'تي',
      'ني'
    ]) {
      if (word.endsWith(suffix) && word.length > suffix.length + 2) {
        word = word.substring(0, word.length - suffix.length);
        break;
      }
    }
    return word;
  }

  /// Enhanced fuzzy matching with stemming and prefix matching.
  bool _matches(String normalizedInput, List<String> keywords) {
    final inputWords =
        normalizedInput.split(' ').where((w) => w.length > 1).toList();
    final inputStems = inputWords.map(_stem).toList();

    for (final k in keywords) {
      final nk = _normalize(k);
      // Direct substring match
      if (normalizedInput.contains(nk)) return true;

      final kwWords = nk.split(' ').where((w) => w.length > 1).toList();
      final kwStems = kwWords.map(_stem).toList();

      if (kwStems.length == 1 && kwStems.first.length > 1) {
        final stem = kwStems.first;
        // Single keyword: stemmed word or prefix match
        if (inputStems.any(
            (w) => w == stem || w.startsWith(stem) || stem.startsWith(w))) {
          return true;
        }
      } else if (kwStems.length >= 2) {
        // Multi-word: 60% of stemmed words must match
        final threshold = (kwStems.length * 0.6).ceil();
        final matchCount = kwStems
            .where((s) => inputStems
                .any((w) => w == s || w.startsWith(s) || s.startsWith(w)))
            .length;
        if (matchCount >= threshold) return true;
      }
    }
    return false;
  }

  String _fmt(double amount, String sym) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)} م $sym';
    }
    if (amount >= 1000) return '${(amount / 1000).toStringAsFixed(1)} ك $sym';
    return '${amount.toStringAsFixed(2)} $sym';
  }

  Map<String, dynamic>? _parseAddExpense(String input) {
    if (!_matches(input, [
      'اضف',
      'سجل',
      'دفعت',
      'اشتريت',
      'صرفت',
      'حط',
      'ضيف',
      'اضافه',
      'سجلي',
      'ابي اضيف',
      'اريد اضافه',
      'ابي اسجل',
      'شريت',
      'اخذت',
      'دفعنا',
      'صرفنا',
      'حطلي',
      'خلني اضيف',
      'مصروف جديد',
      'شحنت',
      'شحن',
      'عبيت',
      'فاتوره',
      'دفعت فاتوره',
    ])) {
      return null;
    }

    // Extract amount
    double? amount;
    final numRe = RegExp(r'(\d+(?:\.\d+)?)');
    final numMatch = numRe.firstMatch(input);
    if (numMatch != null) {
      amount = double.tryParse(numMatch.group(1)!);
    }
    amount ??= VoiceInputService.parseSpokenNumber(input);
    if (amount == null || amount <= 0) return null;

    // Extract category
    final categories = {
      'طعام': 'طعام ومشروبات',
      'اكل': 'طعام ومشروبات',
      'مطعم': 'طعام ومشروبات',
      'غداء': 'طعام ومشروبات',
      'غدا': 'طعام ومشروبات',
      'عشاء': 'طعام ومشروبات',
      'عشا': 'طعام ومشروبات',
      'فطور': 'طعام ومشروبات',
      'قهوه': 'طعام ومشروبات',
      'شاي': 'طعام ومشروبات',
      'ماكدونالدز': 'طعام ومشروبات',
      'برجر': 'طعام ومشروبات',
      'بيتزا': 'طعام ومشروبات',
      'مشروب': 'طعام ومشروبات',
      'سوبر ماركت': 'طعام ومشروبات',
      'بقاله': 'طعام ومشروبات',
      'خضار': 'طعام ومشروبات',
      'حلويات': 'طعام ومشروبات',
      'مواصلات': 'مواصلات',
      'تاكسي': 'مواصلات',
      'اوبر': 'مواصلات',
      'كريم': 'مواصلات',
      'سياره': 'مواصلات',
      'وقود': 'مواصلات',
      'بنزين': 'مواصلات',
      'باص': 'مواصلات',
      'نقل': 'مواصلات',
      'طياره': 'مواصلات',
      'موقف': 'مواصلات',
      'صحه': 'صحة وطب',
      'دواء': 'صحة وطب',
      'طبيب': 'صحة وطب',
      'صيدليه': 'صحة وطب',
      'مستشفي': 'صحة وطب',
      'عياده': 'صحة وطب',
      'علاج': 'صحة وطب',
      'تحاليل': 'صحة وطب',
      'اسنان': 'صحة وطب',
      'نظارات': 'صحة وطب',
      'تسوق': 'تسوق وملابس',
      'ملابس': 'تسوق وملابس',
      'شراء': 'تسوق وملابس',
      'مول': 'تسوق وملابس',
      'جزمه': 'تسوق وملابس',
      'حذاء': 'تسوق وملابس',
      'ترفيه': 'ترفيه',
      'كافيه': 'ترفيه',
      'سينما': 'ترفيه',
      'لعبه': 'ترفيه',
      'فيلم': 'ترفيه',
      'العاب': 'ترفيه',
      'رحله': 'ترفيه',
      'سفر': 'ترفيه',
      'فندق': 'ترفيه',
      'فاتوره': 'مسكن وفواتير',
      'ايجار': 'مسكن وفواتير',
      'كهرباء': 'مسكن وفواتير',
      'ماء': 'مسكن وفواتير',
      'انترنت': 'مسكن وفواتير',
      'نت': 'مسكن وفواتير',
      'جوال': 'مسكن وفواتير',
      'موبايل': 'مسكن وفواتير',
      'غاز': 'مسكن وفواتير',
      'صيانه': 'مسكن وفواتير',
      'شحن': 'مسكن وفواتير',
      'شحنت': 'مسكن وفواتير',
      'تلفون': 'مسكن وفواتير',
      'هاتف': 'مسكن وفواتير',
      'اتصالات': 'مسكن وفواتير',
      'خط': 'مسكن وفواتير',
      'عبيت': 'مسكن وفواتير',
      'رصيد جوال': 'مسكن وفواتير',
      'stc': 'مسكن وفواتير',
      'زين': 'مسكن وفواتير',
      'موبايلي': 'مسكن وفواتير',
      'تعليم': 'تعليم',
      'كتاب': 'تعليم',
      'دوره': 'تعليم',
      'مدرسه': 'تعليم',
      'جامعه': 'تعليم',
      'دراسه': 'تعليم',
      'اشتراك': 'تعليم',
      'تحويل': 'تحويلات',
      'هديه': 'هدايا وتبرعات',
      'تبرع': 'هدايا وتبرعات',
      'صدقه': 'هدايا وتبرعات',
      'زكاه': 'هدايا وتبرعات',
    };

    String category = 'أخرى';
    final normalizedInput = _normalize(input);
    for (final entry in categories.entries) {
      if (normalizedInput.contains(_normalize(entry.key))) {
        category = entry.value;
        break;
      }
    }

    return {
      'amount': amount,
      'category': category,
      'title': _extractTitle(input, amount) ?? category,
    };
  }

  String? _extractTitle(String input, double amount) {
    final cleaned = input
        .replaceAll(
            RegExp(
                r'أضف|سجل|دفعت|اشتريت|صرفت|حط|ضيف|مصروف|ريال|درهم|دولار|شحنت|شحن|عبيت'),
            '')
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), '')
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Multi-turn Conversation Handler
  // ──────────────────────────────────────────────────────────────────────────

  AssistantResponse _handleConversation(
    String lower,
    String rawCommand,
    FinanceProvider finance,
    SettingsProvider settings,
    String sym,
  ) {
    // Allow user to cancel
    if (_matches(lower,
        ['الغاء', 'الغي', 'لا', 'كنسل', 'توقف', 'خلاص', 'بس', 'لا شكرا'])) {
      _convState = _ConvState.idle;
      _pendingData.clear();
      return const AssistantResponse(
        message: '✅ تم الإلغاء. كيف أساعدك؟ 💬',
      );
    }

    switch (_convState) {
      case _ConvState.awaitingAmount:
        final amount = _extractAmount(lower);
        if (amount == null || amount <= 0) {
          return const AssistantResponse(
            message: '🔢 لم أفهم المبلغ. اكتب الرقم فقط.\n'
                'مثال: 50 أو 100 أو خمسين\n\n'
                '(قل "إلغاء" للتراجع)',
          );
        }
        _pendingData['amount'] = amount;

        // For income/deduction: check if we have a name already
        if (_pendingActionType == AssistantActionType.addIncome) {
          if (_pendingData.containsKey('name') &&
              _pendingData['name'] != null) {
            return _executeFromPending(finance, sym);
          }
          _convState = _ConvState.awaitingName;
          return AssistantResponse(
            message: '✅ المبلغ: ${_fmt(amount, sym)}\n\n'
                'ما اسم مصدر الدخل؟\n'
                '💼 راتب  •  🏪 عمل إضافي  •  🏠 إيجار  •  💰 أخرى\n\n'
                '(قل الاسم)',
          );
        }
        if (_pendingActionType == AssistantActionType.addDeduction) {
          if (_pendingData.containsKey('name') &&
              _pendingData['name'] != null) {
            return _executeFromPending(finance, sym);
          }
          _convState = _ConvState.awaitingName;
          return AssistantResponse(
            message: '✅ المبلغ: ${_fmt(amount, sym)}\n\n'
                'ما اسم الاستقطاع؟\n'
                '🚗 قسط سيارة  •  🏠 قسط بيت  •  🛡️ تأمين\n'
                '📱 اشتراك  •  💳 قرض  •  💰 أخرى\n\n'
                '(قل الاسم)',
          );
        }

        if (_pendingActionType == AssistantActionType.depositToGoal) {
          final goals = finance.activeGoals;
          if (goals.length == 1) {
            _pendingData['goalId'] = goals.first.id;
            return _executeFromPending(finance, sym);
          }
          _convState = _ConvState.awaitingName;
          final goalNames =
              goals.take(5).map((g) => '  • ${g.name}').join('\n');
          return AssistantResponse(
            message: '✅ المبلغ: ${_fmt(amount, sym)}\n\n'
                'أي هدف تريد الإيداع فيه؟\n$goalNames\n\n'
                '(قل اسم الهدف)',
          );
        }

        // For addGoal: amount is the target, execute directly
        if (_pendingActionType == AssistantActionType.addGoal) {
          return _executeFromPending(finance, sym);
        }

        // For addBudget: amount is the budget limit, execute directly
        if (_pendingActionType == AssistantActionType.addBudget) {
          return _executeFromPending(finance, sym);
        }

        // For withdrawFromGoal: select goal then execute
        if (_pendingActionType == AssistantActionType.withdrawFromGoal) {
          final goals = finance.activeGoals;
          if (goals.length == 1) {
            _pendingData['goalId'] = goals.first.id;
            _pendingData['goalName'] = goals.first.name;
            return _executeFromPending(finance, sym);
          }
          if (goals.isEmpty) {
            _convState = _ConvState.idle;
            _pendingData.clear();
            return const AssistantResponse(
              message: '🎯 لا توجد أهداف ادخار نشطة لسحب منها.',
            );
          }
          _convState = _ConvState.awaitingName;
          final goalNames =
              goals.take(5).map((g) => '  • ${g.name}').join('\n');
          return AssistantResponse(
            message: '✅ المبلغ: ${_fmt(amount, sym)}\n\n'
                'من أي هدف تريد السحب؟\n$goalNames\n\n'
                '(قل اسم الهدف)',
          );
        }

        // For wallet deposit/withdraw: execute directly
        if (_pendingActionType == AssistantActionType.addToWallet ||
            _pendingActionType == AssistantActionType.withdrawFromWallet) {
          return _executeFromPending(finance, sym);
        }

        // For debt: check if we have person name
        if (_pendingActionType == AssistantActionType.addDebt) {
          if (_pendingData.containsKey('personName')) {
            return _executeFromPending(finance, sym);
          }
          _convState = _ConvState.awaitingName;
          return AssistantResponse(
            message: '✅ المبلغ: ${_fmt(amount, sym)}\n\nما اسم الشخص؟ 👤',
          );
        }

        // For expense: check category
        if (_pendingData.containsKey('category') &&
            _pendingData['category'] != null) {
          return _executeFromPending(finance, sym);
        }
        _convState = _ConvState.awaitingCategory;
        return AssistantResponse(
          message: '✅ المبلغ: ${_fmt(amount, sym)}\n\n'
              'اختر الفئة:\n'
              '🍔 طعام  •  🚗 مواصلات  •  🏥 صحة\n'
              '🛍️ تسوق  •  🎬 ترفيه  •  🏠 مسكن\n'
              '📚 تعليم  •  📱 اتصالات  •  💸 أخرى\n\n'
              '(قل اسم الفئة)',
        );

      case _ConvState.awaitingCategory:
        final category = _matchCategory(lower);
        _pendingData['category'] = category;
        _pendingData['title'] ??= category;
        if (!_pendingData.containsKey('amount') ||
            _pendingData['amount'] == null) {
          _convState = _ConvState.awaitingAmount;
          return AssistantResponse(
            message: '✅ الفئة: $category\n\nكم المبلغ؟ 💰',
          );
        }
        return _executeFromPending(finance, sym);

      case _ConvState.awaitingName:
        final name = rawCommand.trim();
        if (name.isEmpty) {
          return const AssistantResponse(
            message: '❓ لم أفهم الاسم. اكتب اسم مختصر.\n\n'
                '(قل "إلغاء" للتراجع)',
          );
        }
        // For depositToGoal: match goal by name
        if (_pendingActionType == AssistantActionType.depositToGoal) {
          final goals = finance.activeGoals;
          final normalizedName = _normalize(name);
          SavingsGoal? matched;
          for (final g in goals) {
            if (_normalize(g.name).contains(normalizedName) ||
                normalizedName.contains(_normalize(g.name))) {
              matched = g;
              break;
            }
          }
          if (matched == null && goals.isNotEmpty) {
            matched = goals.first;
          }
          if (matched != null) {
            _pendingData['goalId'] = matched.id;
            _pendingData['goalName'] = matched.name;
            _pendingData['goalSaved'] = matched.savedAmount;
            _pendingData['goalTarget'] = matched.targetAmount;
          }
          if (!_pendingData.containsKey('amount') ||
              _pendingData['amount'] == null) {
            _convState = _ConvState.awaitingAmount;
            return AssistantResponse(
              message: '✅ الهدف: ${matched?.name ?? name}\n\nكم تريد إيداع؟ 💰',
            );
          }
          return _executeFromPending(finance, sym);
        }
        // For withdrawFromGoal: match goal by name
        if (_pendingActionType == AssistantActionType.withdrawFromGoal) {
          final goals = finance.activeGoals;
          final normalizedName = _normalize(name);
          SavingsGoal? matched;
          for (final g in goals) {
            if (_normalize(g.name).contains(normalizedName) ||
                normalizedName.contains(_normalize(g.name))) {
              matched = g;
              break;
            }
          }
          matched ??= goals.isNotEmpty ? goals.first : null;
          if (matched != null) {
            _pendingData['goalId'] = matched.id;
            _pendingData['goalName'] = matched.name;
          }
          if (!_pendingData.containsKey('amount') ||
              _pendingData['amount'] == null) {
            _convState = _ConvState.awaitingAmount;
            return AssistantResponse(
              message: '✅ الهدف: ${matched?.name ?? name}\n\nكم تريد سحب؟ 💰',
            );
          }
          return _executeFromPending(finance, sym);
        }
        _pendingData['name'] = name;
        // For debts: set personName
        if (_pendingActionType == AssistantActionType.addDebt) {
          _pendingData['personName'] = name;
        }
        // For deductions, also detect category
        if (_pendingActionType == AssistantActionType.addDeduction) {
          _pendingData['category'] = _matchDeductionCategory(lower);
        }
        if (!_pendingData.containsKey('amount') ||
            _pendingData['amount'] == null) {
          _convState = _ConvState.awaitingAmount;
          return AssistantResponse(
            message: '✅ الاسم: $name\n\nكم المبلغ؟ 💰',
          );
        }
        return _executeFromPending(finance, sym);

      case _ConvState.awaitingConfirmation:
        if (_matches(lower, [
          'نعم',
          'اي',
          'صح',
          'تمام',
          'اكيد',
          'موافق',
          'اوك',
          'ماشي',
          'يلا'
        ])) {
          return _executeFromPending(finance, sym);
        }
        _convState = _ConvState.idle;
        _pendingData.clear();
        return const AssistantResponse(message: '✅ تم الإلغاء. كيف أساعدك؟');

      default:
        _convState = _ConvState.idle;
        _pendingData.clear();
        return process(
            command: rawCommand, finance: finance, settings: settings);
    }
  }

  AssistantResponse _executeFromPending(FinanceProvider finance, String sym) {
    _convState = _ConvState.idle;
    final amount = (_pendingData['amount'] as double?) ?? 0;
    final actionType = _pendingActionType;

    if (actionType == AssistantActionType.depositToGoal) {
      final goalId = _pendingData['goalId'] as int?;
      final goalName = (_pendingData['goalName'] as String?) ?? 'هدف';
      final goalSaved = (_pendingData['goalSaved'] as double?) ?? 0;
      final goalTarget = (_pendingData['goalTarget'] as double?) ?? 0;
      _pendingData.clear();
      if (goalId == null) {
        return const AssistantResponse(
          message: '❌ لم أتمكن من تحديد الهدف. حاول مرة أخرى.',
        );
      }
      return AssistantResponse(
        message: '✅ تم إيداع ${_fmt(amount, sym)} في هدف "$goalName"!\n'
            '📊 المدّخر: ${_fmt(goalSaved + amount, sym)} / ${_fmt(goalTarget, sym)}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.depositToGoal,
          data: {'id': goalId, 'amount': amount},
        ),
      );
    }

    if (actionType == AssistantActionType.addToWallet) {
      final walletId = _pendingData['walletId'] as int?;
      final walletName = (_pendingData['walletName'] as String?) ?? 'محفظة';
      _pendingData.clear();
      if (walletId != null) {
        return AssistantResponse(
          message: '✅ تم إيداع ${_fmt(amount, sym)} في $walletName',
          action: AssistantAction(
            type: AssistantActionType.addToWallet,
            data: {'walletId': walletId, 'amount': amount},
          ),
        );
      }
      final wallets = finance.activeWallets;
      if (wallets.isNotEmpty) {
        return AssistantResponse(
          message: '✅ تم إيداع ${_fmt(amount, sym)} في ${wallets.first.name}',
          action: AssistantAction(
            type: AssistantActionType.addToWallet,
            data: {'walletId': wallets.first.id, 'amount': amount},
          ),
        );
      }
      return const AssistantResponse(message: '❌ لا توجد محافظ مسجلة.');
    }

    if (actionType == AssistantActionType.withdrawFromWallet) {
      final walletId = _pendingData['walletId'] as int?;
      final walletName = (_pendingData['walletName'] as String?) ?? 'محفظة';
      _pendingData.clear();
      if (walletId != null) {
        return AssistantResponse(
          message: '✅ تم سحب ${_fmt(amount, sym)} من $walletName',
          action: AssistantAction(
            type: AssistantActionType.withdrawFromWallet,
            data: {'walletId': walletId, 'amount': amount},
          ),
        );
      }
      return const AssistantResponse(message: '❌ لم أتمكن من تحديد المحفظة.');
    }

    if (actionType == AssistantActionType.addDebt) {
      final personName = (_pendingData['personName'] as String?) ?? 'شخص';
      final debtType = (_pendingData['debtType'] as String?) ?? 'i_owe';
      _pendingData.clear();
      return AssistantResponse(
        message: '✅ تم تسجيل دين:\n'
            '👤 $personName\n'
            '💰 ${_fmt(amount, sym)}\n'
            '📂 ${debtType == 'owed_to_me' ? 'دين لي' : 'دين عليّ'}\n\n'
            '💬 هل تريد شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.addDebt,
          data: {
            'personName': personName,
            'amount': amount,
            'debtType': debtType
          },
        ),
      );
    }

    if (actionType == AssistantActionType.addIncome) {
      final name = (_pendingData['name'] as String?) ?? 'دخل';
      final type = (_pendingData['type'] as String?) ?? 'salary';
      _pendingData.clear();
      return AssistantResponse(
        message: '✅ تم إضافة مصدر دخل جديد:\n'
            '📝 $name\n'
            '💰 ${_fmt(amount, sym)}\n'
            '📂 ${type == 'salary' ? 'راتب' : 'دخل إضافي'}\n\n'
            '💬 هل تريد إضافة شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.addIncome,
          data: {'amount': amount, 'name': name, 'type': type},
        ),
      );
    }

    if (actionType == AssistantActionType.addDeduction) {
      final name = (_pendingData['name'] as String?) ?? 'استقطاع';
      final category = (_pendingData['category'] as String?) ?? 'أخرى';
      _pendingData.clear();
      return AssistantResponse(
        message: '✅ تم إضافة استقطاع جديد:\n'
            '📝 $name\n'
            '💰 ${_fmt(amount, sym)}\n'
            '📂 $category\n\n'
            '💬 هل تريد إضافة شيء آخر؟',
        action: AssistantAction(
          type: AssistantActionType.addDeduction,
          data: {'amount': amount, 'name': name, 'category': category},
        ),
      );
    }

    if (actionType == AssistantActionType.addGoal) {
      final name = (_pendingData['name'] as String?) ?? 'هدف ادخار';
      _pendingData.clear();
      return AssistantResponse(
        message: '✅ تم إنشاء هدف ادخار جديد:\n'
            '🎯 $name\n'
            '💰 الهدف: ${_fmt(amount, sym)}\n\n'
            '💬 ابدأ بالإيداع فيه بقول "أودع في $name"',
        action: AssistantAction(
          type: AssistantActionType.addGoal,
          data: {'name': name, 'targetAmount': amount},
        ),
      );
    }

    if (actionType == AssistantActionType.addBudget) {
      final category = (_pendingData['category'] as String?) ?? 'أخرى';
      _pendingData.clear();
      return AssistantResponse(
        message: '✅ تم تحديد ميزانية جديدة:\n'
            '📂 $category\n'
            '💰 الحد: ${_fmt(amount, sym)}\n\n'
            '💬 سأنبهك عند تجاوز هذا الحد!',
        action: AssistantAction(
          type: AssistantActionType.addBudget,
          data: {'category': category, 'amount': amount},
        ),
      );
    }

    if (actionType == AssistantActionType.withdrawFromGoal) {
      final goalId = _pendingData['goalId'] as int?;
      final goalName = (_pendingData['goalName'] as String?) ?? 'هدف';
      _pendingData.clear();
      if (goalId == null) {
        return const AssistantResponse(
          message: '❌ لم أتمكن من تحديد الهدف. حاول مرة أخرى.',
        );
      }
      return AssistantResponse(
        message: '✅ تم سحب ${_fmt(amount, sym)} من هدف "$goalName"',
        action: AssistantAction(
          type: AssistantActionType.withdrawFromGoal,
          data: {'id': goalId, 'amount': amount},
        ),
      );
    }

    // Default: expense
    final category = (_pendingData['category'] as String?) ?? 'أخرى';
    final title = (_pendingData['title'] as String?) ?? category;
    _pendingData.clear();
    return AssistantResponse(
      message: '✅ تم إضافة مصروف جديد:\n'
          '📝 $title\n'
          '💰 ${_fmt(amount, sym)}\n'
          '📂 $category\n\n'
          '💬 هل تريد إضافة مصروف آخر؟',
      action: AssistantAction(
        type: AssistantActionType.addExpense,
        data: {'amount': amount, 'category': category, 'title': title},
      ),
    );
  }

  String _matchCategory(String input) {
    final catMap = {
      'طعام ومشروبات': [
        'طعام',
        'اكل',
        'مطعم',
        'غداء',
        'عشاء',
        'فطور',
        'قهوه',
        'مشروب',
        'بقاله',
        'سوبر',
        'خضار',
        'حلويات',
        'برجر',
        'بيتزا',
        'شاورما',
        'كبسه',
        'رز',
        'دجاج',
        'لحم',
        'سمك',
        'عصير',
        'خبز',
        'حليب',
        'فاكهه',
        'سناك',
        'وجبه',
        'مقهي',
        'كافتيريا',
        'بوفيه',
        'منيو',
        'توصيل طعام',
        'هنقرستيشن',
        'طلبات',
        'جاهز',
        'مرسول',
        'كاري',
        'شاي',
        'ماء',
        'مياه',
        'ايس كريم',
        'كيك',
        'معجنات',
        'فلافل',
      ],
      'مواصلات': [
        'مواصلات',
        'تاكسي',
        'اوبر',
        'كريم',
        'سياره',
        'وقود',
        'بنزين',
        'باص',
        'نقل',
        'موقف',
        'طياره',
        'مترو',
        'قطار',
        'ديزل',
        'تذكره',
        'مواقف',
        'غسيل سياره',
        'زيت',
        'اطارات',
        'صيانه سياره',
        'تامين سياره',
        'رخصه',
        'نقليه',
        'سفر',
      ],
      'صحة وطب': [
        'صحه',
        'طب',
        'دواء',
        'طبيب',
        'صيدليه',
        'مستشفي',
        'عياده',
        'علاج',
        'تحاليل',
        'اسنان',
        'نظارات',
        'عمليه',
        'راقيه',
        'مختبر',
        'اشعه',
        'فحص',
        'فيتامين',
        'مكمل',
        'دكتور',
        'كلينك',
        'تجميل',
        'جلديه',
        'عيون',
      ],
      'تسوق وملابس': [
        'تسوق',
        'ملابس',
        'شراء',
        'مول',
        'جزمه',
        'حذاء',
        'عطر',
        'ساعه',
        'شنطه',
        'نظاره',
        'اكسسوار',
        'ماركه',
        'قميص',
        'بنطلون',
        'فستان',
        'عبايه',
        'ثوب',
        'شماغ',
        'هدوم',
        'لبس',
      ],
      'ترفيه': [
        'ترفيه',
        'كافيه',
        'سينما',
        'لعبه',
        'فيلم',
        'العاب',
        'رحله',
        'سفر',
        'فندق',
        'حديقه',
        'جيم',
        'نادي',
        'حفله',
        'مسبح',
        'ملاهي',
        'بلاي ستيشن',
        'نتفلكس',
        'يوتيوب',
        'اشتراك ترفيهي',
        'سبوتفاي',
        'ستاربكس',
        'تيك توك',
      ],
      'مسكن وفواتير': [
        'فاتوره',
        'ايجار',
        'كهرباء',
        'ماء',
        'انترنت',
        'نت',
        'غاز',
        'صيانه',
        'شحن',
        'شحنت',
        'جوال',
        'موبايل',
        'تلفون',
        'هاتف',
        'اتصالات',
        'خط',
        'عبيت',
        'اثاث',
        'ديكور',
        'تنظيف',
        'حارس',
        'عقار',
        'رهن',
        'مكيف',
        'سباك',
        'كهربائي',
        'فني',
        'تصليح',
        'بويه',
        'دهان',
      ],
      'تعليم': [
        'تعليم',
        'كتاب',
        'دوره',
        'مدرسه',
        'جامعه',
        'دراسه',
        'كورس',
        'معهد',
        'تدريب',
        'شهاده',
        'امتحان',
        'رسوم دراسيه',
        'قرطاسيه',
        'لابتوب',
        'ايباد',
        'حقيبه',
        'مذكره',
      ],
      'هدايا وتبرعات': [
        'هديه',
        'تبرع',
        'صدقه',
        'زكاه',
        'هدايا',
        'مناسبه',
        'عيديه',
        'نذر',
        'خير',
        'جمعيه',
      ],
      'تحويلات': [
        'تحويل',
        'حواله',
        'ويسترن',
        'حواله بنكيه',
        'تحويل دولي',
        'ارسال فلوس',
        'تحويل راتب',
      ],
    };
    final normalized = _normalize(input);
    for (final entry in catMap.entries) {
      for (final keyword in entry.value) {
        if (normalized.contains(_normalize(keyword))) return entry.key;
      }
    }
    return 'أخرى';
  }

  double? _extractAmount(String input) {
    final numRe = RegExp(r'(\d+(?:\.\d+)?)');
    final numMatch = numRe.firstMatch(input);
    if (numMatch != null) {
      return double.tryParse(numMatch.group(1)!);
    }
    return VoiceInputService.parseSpokenNumber(input);
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Income Parsing
  // ──────────────────────────────────────────────────────────────────────────

  Map<String, dynamic>? _parseAddIncome(String input) {
    // Extract amount
    double? amount;
    final numRe = RegExp(r'(\d+(?:\.\d+)?)');
    final numMatch = numRe.firstMatch(input);
    if (numMatch != null) {
      amount = double.tryParse(numMatch.group(1)!);
    }
    amount ??= VoiceInputService.parseSpokenNumber(input);
    if (amount == null || amount <= 0) return null;

    // Detect type
    String type = 'salary';
    final normalized = _normalize(input);
    if (_matches(normalized,
        ['اضافي', 'عمل حر', 'مكافاه', 'بونس', 'علاوه', 'ايجار', 'استثمار'])) {
      type = 'extra';
    }

    // Extract name
    String name = type == 'salary' ? 'راتب' : 'دخل إضافي';
    final incomeNames = {
      'راتب': 'راتب',
      'معاش': 'معاش',
      'عمل حر': 'عمل حر',
      'مكافاه': 'مكافأة',
      'بونس': 'بونص',
      'علاوه': 'علاوة',
      'ايجار': 'إيجار',
      'استثمار': 'استثمار',
      'تجاره': 'تجارة',
      'ربح': 'ربح',
      'عموله': 'عمولة',
    };
    for (final entry in incomeNames.entries) {
      if (normalized.contains(_normalize(entry.key))) {
        name = entry.value;
        break;
      }
    }

    return {'amount': amount, 'name': name, 'type': type};
  }

  // ──────────────────────────────────────────────────────────────────────────
  //  Deduction Parsing
  // ──────────────────────────────────────────────────────────────────────────

  Map<String, dynamic>? _parseAddDeduction(String input) {
    // Extract amount
    double? amount;
    final numRe = RegExp(r'(\d+(?:\.\d+)?)');
    final numMatch = numRe.firstMatch(input);
    if (numMatch != null) {
      amount = double.tryParse(numMatch.group(1)!);
    }
    amount ??= VoiceInputService.parseSpokenNumber(input);
    if (amount == null || amount <= 0) return null;

    final normalized = _normalize(input);
    final category = _matchDeductionCategory(normalized);
    String name = category;

    return {'amount': amount, 'name': name, 'category': category};
  }

  String _matchDeductionCategory(String input) {
    final catMap = {
      'قسط السيارة': ['سياره', 'قسط سياره', 'قسط السياره', 'تمويل سياره'],
      'قسط القرض': ['قرض', 'قسط', 'دين', 'سلفه', 'تمويل', 'قسط شهري'],
      'التأمين': ['تامين', 'تامينات', 'ضمان', 'تامين صحي', 'تامين سياره'],
      'الإنترنت': ['انترنت', 'نت', 'واي فاي', 'فايبر', 'الياف'],
      'الجوال': [
        'جوال',
        'موبايل',
        'هاتف',
        'تلفون',
        'خط',
        'شريحه',
        'سوا',
        'زين',
        'موبايلي',
        'stc'
      ],
      'إيجار': ['ايجار', 'اجار', 'بيت', 'سكن', 'شقه', 'استوديو'],
      'كهرباء': ['كهرباء', 'كهربا', 'فاتوره كهرباء'],
      'ماء': ['ماء', 'مي', 'ميه', 'فاتوره ماء'],
      'اشتراك': [
        'اشتراك',
        'عضويه',
        'نادي',
        'جيم',
        'نتفلكس',
        'سبوتفاي',
        'ابل',
        'يوتيوب'
      ],
      'ادخار': ['ادخار', 'توفير', 'حصاله', 'استثمار'],
      'زكاة': ['زكاه', 'زكاة', 'صدقه'],
      'تعليم': ['تعليم', 'مدرسه', 'جامعه', 'دراسه', 'اقساط مدرسه', 'رسوم'],
      'غاز': ['غاز', 'فاتوره غاز', 'اسطوانه'],
    };
    final normalized = _normalize(input);
    for (final entry in catMap.entries) {
      for (final keyword in entry.value) {
        if (normalized.contains(_normalize(keyword))) return entry.key;
      }
    }
    return 'أخرى';
  }
}
