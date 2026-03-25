class Deduction {
  final int? id;
  final String name;
  final double amount;
  final String amountType; // 'fixed' | 'percentage'
  final String category;
  final int deductDay; // day of month
  final String frequency; // 'monthly' | 'yearly' | 'weekly'
  final bool isActive;
  final DateTime createdAt;

  Deduction({
    this.id,
    required this.name,
    required this.amount,
    this.amountType = 'fixed',
    this.category = 'أخرى',
    this.deductDay = 1,
    this.frequency = 'monthly',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double computeAmount(double totalSalary) {
    if (amountType == 'percentage') {
      return totalSalary * (amount / 100);
    }
    return amount;
  }

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'amount': amount,
    'amount_type': amountType,
    'category': category,
    'deduct_day': deductDay,
    'frequency': frequency,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
  };

  factory Deduction.fromMap(Map<String, dynamic> m) => Deduction(
    id: m['id'] as int?,
    name: m['name'] as String,
    amount: (m['amount'] as num).toDouble(),
    amountType: m['amount_type'] as String? ?? 'fixed',
    category: m['category'] as String? ?? 'أخرى',
    deductDay: m['deduct_day'] as int? ?? 1,
    frequency: m['frequency'] as String? ?? 'monthly',
    isActive: (m['is_active'] as int? ?? 1) == 1,
    createdAt: DateTime.parse(m['created_at'] as String),
  );

  Deduction copyWith({
    int? id,
    String? name,
    double? amount,
    String? amountType,
    String? category,
    int? deductDay,
    String? frequency,
    bool? isActive,
  }) => Deduction(
    id: id ?? this.id,
    name: name ?? this.name,
    amount: amount ?? this.amount,
    amountType: amountType ?? this.amountType,
    category: category ?? this.category,
    deductDay: deductDay ?? this.deductDay,
    frequency: frequency ?? this.frequency,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );

  static List<String> get predefinedCategories => [
    'قسط السيارة',
    'قسط القرض',
    'التأمين',
    'الإنترنت',
    'الكهرباء',
    'الماء',
    'الضرائب',
    'الضمان الاجتماعي',
    'استقطاع العمل',
    'الإيجار',
    'أخرى',
  ];
}
