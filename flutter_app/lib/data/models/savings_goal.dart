class SavingsGoal {
  final int? id;
  final String name;
  final String icon;
  final double targetAmount;
  final double savedAmount;
  final DateTime? deadline;
  final String createdAt;

  const SavingsGoal({
    this.id,
    required this.name,
    required this.icon,
    required this.targetAmount,
    this.savedAmount = 0,
    this.deadline,
    required this.createdAt,
  });

  double get progressPercent =>
      targetAmount > 0 ? (savedAmount / targetAmount).clamp(0.0, 1.0) : 0.0;
  bool get isCompleted => savedAmount >= targetAmount;
  double get remaining =>
      (targetAmount - savedAmount).clamp(0.0, double.infinity);

  SavingsGoal copyWith({
    int? id,
    String? name,
    String? icon,
    double? targetAmount,
    double? savedAmount,
    DateTime? deadline,
    String? createdAt,
  }) =>
      SavingsGoal(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        targetAmount: targetAmount ?? this.targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        deadline: deadline ?? this.deadline,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'icon': icon,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'deadline': deadline?.toIso8601String(),
        'created_at': createdAt,
      };

  factory SavingsGoal.fromMap(Map<String, dynamic> m) => SavingsGoal(
        id: m['id'] as int?,
        name: m['name'] as String,
        icon: m['icon'] as String? ?? '🎯',
        targetAmount: (m['target_amount'] as num).toDouble(),
        savedAmount: (m['saved_amount'] as num? ?? 0).toDouble(),
        deadline: m['deadline'] != null
            ? DateTime.parse(m['deadline'] as String)
            : null,
        createdAt: m['created_at'] as String,
      );

  static const List<String> predefinedIcons = [
    '🎯',
    '🏠',
    '🚗',
    '✈️',
    '💻',
    '📱',
    '🎓',
    '💍',
    '🏋️',
    '🌴',
    '💰',
    '🏦',
    '🎁',
    '⚽',
    '🎮',
    '📸',
    '🛋️',
    '🎺',
    '🧳',
    '🏖️',
    '⌚',
    '🎨',
    '📚',
    '🐾',
  ];
}
