class RecurringExpense {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final String frequency; // 'daily' | 'weekly' | 'monthly' | 'yearly'
  final bool isActive;
  final DateTime startDate;
  final DateTime createdAt;

  RecurringExpense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    this.frequency = 'monthly',
    this.isActive = true,
    required this.startDate,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get monthlyEquivalent {
    switch (frequency) {
      case 'daily':
        return amount * 30;
      case 'weekly':
        return amount * 4;
      case 'monthly':
        return amount;
      case 'yearly':
        return amount / 12;
      default:
        return amount;
    }
  }

  String get frequencyLabel {
    switch (frequency) {
      case 'daily':
        return 'يومي';
      case 'weekly':
        return 'أسبوعي';
      case 'monthly':
        return 'شهري';
      case 'yearly':
        return 'سنوي';
      default:
        return frequency;
    }
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'frequency': frequency,
        'is_active': isActive ? 1 : 0,
        'start_date': startDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  factory RecurringExpense.fromMap(Map<String, dynamic> m) => RecurringExpense(
        id: m['id'] as int?,
        title: m['title'] as String,
        amount: (m['amount'] as num).toDouble(),
        category: m['category'] as String,
        frequency: m['frequency'] as String? ?? 'monthly',
        isActive: (m['is_active'] as int? ?? 1) == 1,
        startDate: DateTime.parse(m['start_date'] as String),
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  RecurringExpense copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    String? frequency,
    bool? isActive,
    DateTime? startDate,
  }) =>
      RecurringExpense(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        frequency: frequency ?? this.frequency,
        isActive: isActive ?? this.isActive,
        startDate: startDate ?? this.startDate,
        createdAt: createdAt,
      );
}
