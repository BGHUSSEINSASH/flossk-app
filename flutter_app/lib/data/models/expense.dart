class Expense {
  final int? id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String? note;
  final String? attachmentPath;
  final DateTime createdAt;

  Expense({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    this.note,
    this.attachmentPath,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String(),
        'note': note,
        'attachment_path': attachmentPath,
        'created_at': createdAt.toIso8601String(),
      };

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as int?,
        title: m['title'] as String,
        amount: (m['amount'] as num).toDouble(),
        category: m['category'] as String,
        date: DateTime.parse(m['date'] as String),
        note: m['note'] as String?,
        attachmentPath: m['attachment_path'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  Expense copyWith({
    int? id,
    String? title,
    double? amount,
    String? category,
    DateTime? date,
    String? note,
    String? attachmentPath,
  }) =>
      Expense(
        id: id ?? this.id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        date: date ?? this.date,
        note: note ?? this.note,
        attachmentPath: attachmentPath ?? this.attachmentPath,
        createdAt: createdAt,
      );

  static List<Map<String, dynamic>> get predefinedCategories => [
        {'name': 'طعام ومشروبات', 'icon': '🍔', 'color': 0xFFEF5350},
        {'name': 'مواصلات', 'icon': '🚗', 'color': 0xFFAB47BC},
        {'name': 'صحة وطب', 'icon': '💊', 'color': 0xFF26A69A},
        {'name': 'تسوق وملابس', 'icon': '🛍️', 'color': 0xFFFF7043},
        {'name': 'ترفيه', 'icon': '🎮', 'color': 0xFFEC407A},
        {'name': 'مسكن وفواتير', 'icon': '🏠', 'color': 0xFF5C6BC0},
        {'name': 'تعليم', 'icon': '📚', 'color': 0xFF26C6DA},
        {'name': 'اشتراكات رقمية', 'icon': '📱', 'color': 0xFF7E57C2},
        {'name': 'وقود وسيارة', 'icon': '⛽', 'color': 0xFF8D6E63},
        {'name': 'سفر وإجازات', 'icon': '✈️', 'color': 0xFF29B6F6},
        {'name': 'أطفال', 'icon': '👶', 'color': 0xFFFF8A65},
        {'name': 'كهرباء وماء وغاز', 'icon': '💡', 'color': 0xFFFDD835},
        {'name': 'تأمين', 'icon': '🛡️', 'color': 0xFF66BB6A},
        {'name': 'هدايا وتبرعات', 'icon': '🎁', 'color': 0xFFE91E63},
        {'name': 'هوايات ورياضة', 'icon': '⚽', 'color': 0xFF42A5F5},
        {'name': 'تحويلات', 'icon': '💸', 'color': 0xFFFFB300},
        {'name': 'أخرى', 'icon': '📌', 'color': 0xFF78909C},
      ];
}
