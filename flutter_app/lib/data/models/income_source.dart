class IncomeSource {
  final int? id;
  final String name;
  final double amount;
  final String currency;
  final int payDay; // 1–31
  final String
      type; // salary|extra|freelance|investment|rental|business|pension|bonus|gift|government
  final bool isActive;
  final DateTime createdAt;

  IncomeSource({
    this.id,
    required this.name,
    required this.amount,
    this.currency = 'SAR',
    this.payDay = 1,
    this.type = 'salary',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static const List<Map<String, dynamic>> incomeTypes = [
    {
      'type': 'salary',
      'label': 'راتب أساسي',
      'icon': 'payments_rounded',
      'color': 0xFF6366F1
    },
    {
      'type': 'extra',
      'label': 'دخل إضافي',
      'icon': 'add_card_rounded',
      'color': 0xFF10B981
    },
    {
      'type': 'freelance',
      'label': 'عمل حر',
      'icon': 'laptop_mac_rounded',
      'color': 0xFFF59E0B
    },
    {
      'type': 'investment',
      'label': 'استثمار',
      'icon': 'trending_up_rounded',
      'color': 0xFF3B82F6
    },
    {
      'type': 'rental',
      'label': 'إيجار عقار',
      'icon': 'home_work_rounded',
      'color': 0xFFEF4444
    },
    {
      'type': 'business',
      'label': 'تجارة',
      'icon': 'storefront_rounded',
      'color': 0xFFEC4899
    },
    {
      'type': 'pension',
      'label': 'تقاعد',
      'icon': 'elderly_rounded',
      'color': 0xFF8B5CF6
    },
    {
      'type': 'bonus',
      'label': 'مكافأة',
      'icon': 'card_giftcard_rounded',
      'color': 0xFF14B8A6
    },
    {
      'type': 'gift',
      'label': 'هدية',
      'icon': 'redeem_rounded',
      'color': 0xFFFF6B6B
    },
    {
      'type': 'government',
      'label': 'معونة حكومية',
      'icon': 'account_balance_rounded',
      'color': 0xFF0EA5E9
    },
  ];

  String get typeLabel {
    final found = incomeTypes.firstWhere(
      (t) => t['type'] == type,
      orElse: () => incomeTypes[1],
    );
    return found['label'] as String;
  }

  int get typeColor {
    final found = incomeTypes.firstWhere(
      (t) => t['type'] == type,
      orElse: () => incomeTypes[1],
    );
    return found['color'] as int;
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'amount': amount,
        'currency': currency,
        'pay_day': payDay,
        'type': type,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory IncomeSource.fromMap(Map<String, dynamic> m) => IncomeSource(
        id: m['id'] as int?,
        name: m['name'] as String,
        amount: (m['amount'] as num).toDouble(),
        currency: m['currency'] as String? ?? 'SAR',
        payDay: m['pay_day'] as int? ?? 1,
        type: m['type'] as String? ?? 'salary',
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  IncomeSource copyWith({
    int? id,
    String? name,
    double? amount,
    String? currency,
    int? payDay,
    String? type,
    bool? isActive,
  }) =>
      IncomeSource(
        id: id ?? this.id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        currency: currency ?? this.currency,
        payDay: payDay ?? this.payDay,
        type: type ?? this.type,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );
}
