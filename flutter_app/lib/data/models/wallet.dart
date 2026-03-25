class Wallet {
  final int? id;
  final String name;
  final String type; // 'salary' | 'mastercard' | 'wallet' | 'bank'
  final double balance;
  final String icon;
  final String color; // hex color
  final bool isActive;
  final DateTime createdAt;

  Wallet({
    this.id,
    required this.name,
    required this.type,
    this.balance = 0,
    this.icon = '💰',
    this.color = '#2563EB',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'type': type,
        'balance': balance,
        'icon': icon,
        'color': color,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Wallet.fromMap(Map<String, dynamic> m) => Wallet(
        id: m['id'] as int?,
        name: m['name'] as String,
        type: m['type'] as String? ?? 'wallet',
        balance: (m['balance'] as num? ?? 0).toDouble(),
        icon: m['icon'] as String? ?? '💰',
        color: m['color'] as String? ?? '#2563EB',
        isActive: (m['is_active'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  Wallet copyWith({
    int? id,
    String? name,
    String? type,
    double? balance,
    String? icon,
    String? color,
    bool? isActive,
  }) =>
      Wallet(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        balance: balance ?? this.balance,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );

  String get typeLabel {
    switch (type) {
      case 'salary':
        return 'راتب';
      case 'mastercard':
        return 'ماستر كارد';
      case 'wallet':
        return 'محفظة';
      case 'bank':
        return 'حساب بنكي';
      default:
        return 'محفظة';
    }
  }

  static List<Map<String, String>> get walletTypes => [
        {'type': 'salary', 'name': 'راتب', 'icon': '💼', 'color': '#10B981'},
        {
          'type': 'mastercard',
          'name': 'ماستر كارد',
          'icon': '💳',
          'color': '#EF4444'
        },
        {'type': 'wallet', 'name': 'محفظتي', 'icon': '👛', 'color': '#7C3AED'},
        {'type': 'bank', 'name': 'حساب بنكي', 'icon': '🏦', 'color': '#2563EB'},
      ];
}

class WalletTransfer {
  final int? id;
  final int fromWalletId;
  final int toWalletId;
  final double amount;
  final String? note;
  final DateTime date;
  final DateTime createdAt;

  WalletTransfer({
    this.id,
    required this.fromWalletId,
    required this.toWalletId,
    required this.amount,
    this.note,
    DateTime? date,
    DateTime? createdAt,
  })  : date = date ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'from_wallet_id': fromWalletId,
        'to_wallet_id': toWalletId,
        'amount': amount,
        'note': note,
        'date': date.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  factory WalletTransfer.fromMap(Map<String, dynamic> m) => WalletTransfer(
        id: m['id'] as int?,
        fromWalletId: m['from_wallet_id'] as int,
        toWalletId: m['to_wallet_id'] as int,
        amount: (m['amount'] as num).toDouble(),
        note: m['note'] as String?,
        date: DateTime.parse(m['date'] as String),
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  WalletTransfer copyWith({
    int? id,
    int? fromWalletId,
    int? toWalletId,
    double? amount,
    String? note,
    DateTime? date,
  }) =>
      WalletTransfer(
        id: id ?? this.id,
        fromWalletId: fromWalletId ?? this.fromWalletId,
        toWalletId: toWalletId ?? this.toWalletId,
        amount: amount ?? this.amount,
        note: note ?? this.note,
        date: date ?? this.date,
        createdAt: createdAt,
      );
}

class Debt {
  final int? id;
  final String personName;
  final double amount;
  final double paidAmount;
  final String type; // 'owed_to_me' | 'i_owe'
  final String? note;
  final DateTime? dueDate;
  final bool isSettled;
  final DateTime createdAt;

  Debt({
    this.id,
    required this.personName,
    required this.amount,
    this.paidAmount = 0,
    required this.type,
    this.note,
    this.dueDate,
    this.isSettled = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get remainingAmount => (amount - paidAmount).clamp(0, double.infinity);
  double get progressPercent =>
      amount > 0 ? (paidAmount / amount).clamp(0.0, 1.0) : 0.0;

  String get typeLabel => type == 'owed_to_me' ? 'دين لي' : 'دين عليّ';

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'person_name': personName,
        'amount': amount,
        'paid_amount': paidAmount,
        'type': type,
        'note': note,
        'due_date': dueDate?.toIso8601String(),
        'is_settled': isSettled ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory Debt.fromMap(Map<String, dynamic> m) => Debt(
        id: m['id'] as int?,
        personName: m['person_name'] as String,
        amount: (m['amount'] as num).toDouble(),
        paidAmount: (m['paid_amount'] as num? ?? 0).toDouble(),
        type: m['type'] as String? ?? 'i_owe',
        note: m['note'] as String?,
        dueDate: m['due_date'] != null
            ? DateTime.parse(m['due_date'] as String)
            : null,
        isSettled: (m['is_settled'] as int? ?? 0) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  Debt copyWith({
    int? id,
    String? personName,
    double? amount,
    double? paidAmount,
    String? type,
    String? note,
    DateTime? dueDate,
    bool? isSettled,
  }) =>
      Debt(
        id: id ?? this.id,
        personName: personName ?? this.personName,
        amount: amount ?? this.amount,
        paidAmount: paidAmount ?? this.paidAmount,
        type: type ?? this.type,
        note: note ?? this.note,
        dueDate: dueDate ?? this.dueDate,
        isSettled: isSettled ?? this.isSettled,
        createdAt: createdAt,
      );
}
