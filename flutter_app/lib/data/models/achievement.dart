class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final String category; // spending, saving, streak, milestone
  final int targetValue;
  int currentValue;
  bool isUnlocked;
  final DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
    required this.targetValue,
    this.currentValue = 0,
    this.isUnlocked = false,
    this.unlockedAt,
  });

  double get progress =>
      targetValue > 0 ? (currentValue / targetValue).clamp(0.0, 1.0) : 0;

  Achievement copyWith(
      {int? currentValue, bool? isUnlocked, DateTime? unlockedAt}) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      icon: icon,
      category: category,
      targetValue: targetValue,
      currentValue: currentValue ?? this.currentValue,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'currentValue': currentValue,
        'isUnlocked': isUnlocked ? 1 : 0,
        'unlockedAt': unlockedAt?.toIso8601String(),
      };

  static Achievement fromSaved(
      Map<String, dynamic> saved, Achievement template) {
    return template.copyWith(
      currentValue: saved['currentValue'] as int? ?? 0,
      isUnlocked: (saved['isUnlocked'] as int? ?? 0) == 1,
      unlockedAt: saved['unlockedAt'] != null
          ? DateTime.tryParse(saved['unlockedAt'] as String)
          : null,
    );
  }

  /// All predefined achievements for the app (Iraqi-themed)
  static List<Achievement> get allAchievements => [
        // ── Spending ──
        Achievement(
          id: 'first_expense',
          title: 'أول مصروف',
          description: 'سجّل أول مصروف لك',
          icon: '🌱',
          category: 'spending',
          targetValue: 1,
        ),
        Achievement(
          id: 'expense_10',
          title: 'محاسب مبتدئ',
          description: 'سجّل 10 مصاريف',
          icon: '📝',
          category: 'spending',
          targetValue: 10,
        ),
        Achievement(
          id: 'expense_50',
          title: 'المحاسب المنظم',
          description: 'سجّل 50 مصروف',
          icon: '🧮',
          category: 'spending',
          targetValue: 50,
        ),
        Achievement(
          id: 'expense_100',
          title: 'خبير المصاريف',
          description: 'سجّل 100 مصروف',
          icon: '🏆',
          category: 'spending',
          targetValue: 100,
        ),
        Achievement(
          id: 'all_categories',
          title: 'المتنوع',
          description: 'سجّل مصاريف في 5 فئات مختلفة',
          icon: '🎨',
          category: 'spending',
          targetValue: 5,
        ),
        // ── Saving ──
        Achievement(
          id: 'first_goal',
          title: 'حلم جديد',
          description: 'أنشئ أول هدف ادخار',
          icon: '🎯',
          category: 'saving',
          targetValue: 1,
        ),
        Achievement(
          id: 'goal_completed',
          title: 'محقق الأحلام',
          description: 'أكمل هدف ادخار واحد',
          icon: '⭐',
          category: 'saving',
          targetValue: 1,
        ),
        Achievement(
          id: 'save_million',
          title: 'نادي المليون 🇮🇶',
          description: 'وفّر مليون دينار عراقي',
          icon: '💰',
          category: 'saving',
          targetValue: 1000000,
        ),
        Achievement(
          id: 'under_budget',
          title: 'الحكيم',
          description: 'أنهِ شهر بدون تجاوز أي ميزانية',
          icon: '🧠',
          category: 'saving',
          targetValue: 1,
        ),
        // ── Streak ──
        Achievement(
          id: 'streak_7',
          title: 'أسبوع منضبط',
          description: 'سجّل مصاريفك 7 أيام متتالية',
          icon: '🔥',
          category: 'streak',
          targetValue: 7,
        ),
        Achievement(
          id: 'streak_30',
          title: 'شهر ذهبي',
          description: 'سجّل مصاريفك 30 يوم متتالي',
          icon: '👑',
          category: 'streak',
          targetValue: 30,
        ),
        Achievement(
          id: 'no_spend_day',
          title: 'يوم بدون إنفاق',
          description: 'لا تصرف شيء ليوم كامل',
          icon: '🛑',
          category: 'streak',
          targetValue: 1,
        ),
        // ── Milestone ──
        Achievement(
          id: 'first_wallet',
          title: 'أول محفظة',
          description: 'أنشئ أول محفظة مالية',
          icon: '💳',
          category: 'milestone',
          targetValue: 1,
        ),
        Achievement(
          id: 'first_transfer',
          title: 'الناقل',
          description: 'قم بأول تحويل بين المحافظ',
          icon: '🔄',
          category: 'milestone',
          targetValue: 1,
        ),
        Achievement(
          id: 'voice_master',
          title: 'المساعد الصوتي',
          description: 'استخدم المساعد الصوتي 10 مرات',
          icon: '🎤',
          category: 'milestone',
          targetValue: 10,
        ),
        Achievement(
          id: 'debt_free',
          title: 'حر من الديون',
          description: 'سدد جميع ديونك',
          icon: '🕊️',
          category: 'milestone',
          targetValue: 1,
        ),
        Achievement(
          id: 'iraqi_saver',
          title: 'العراقي الموفّر',
          description: 'وفّر أكثر من 20% من دخلك الشهري',
          icon: '🇮🇶',
          category: 'milestone',
          targetValue: 1,
        ),
      ];
}
