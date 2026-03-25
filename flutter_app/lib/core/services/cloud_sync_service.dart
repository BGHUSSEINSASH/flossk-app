import 'dart:convert';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';
import '../../data/models/income_source.dart';
import '../../data/models/deduction.dart';
import '../../data/models/expense.dart';

class CloudSyncService {
  CloudSyncService._();
  static final CloudSyncService instance = CloudSyncService._();

  /// تسجيل دخول
  Future<Map<String, dynamic>> login(
      String serverUrl, String email, String password) async {
    final uri = Uri.parse('$serverUrl/auth/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('فشل تسجيل الدخول: ${response.statusCode}');
  }

  /// إنشاء حساب
  Future<Map<String, dynamic>> register(
      String serverUrl, String name, String email, String password) async {
    final uri = Uri.parse('$serverUrl/auth/register');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('فشل إنشاء الحساب: ${response.statusCode}');
  }

  /// رفع البيانات إلى السيرفر
  Future<Map<String, dynamic>> pushData(String serverUrl, String token) async {
    final data = await DatabaseHelper.instance.exportAllData();
    final items = <Map<String, dynamic>>[];

    for (final income in (data['income_sources'] as List)) {
      items.add({
        'localId': income['id']?.toString() ?? '',
        'type': 'income',
        'action': 'upsert',
        'data': income,
        'updatedAt': income['created_at'] ?? DateTime.now().toIso8601String(),
      });
    }
    for (final ded in (data['deductions'] as List)) {
      items.add({
        'localId': ded['id']?.toString() ?? '',
        'type': 'deduction',
        'action': 'upsert',
        'data': ded,
        'updatedAt': ded['created_at'] ?? DateTime.now().toIso8601String(),
      });
    }
    for (final exp in (data['expenses'] as List)) {
      items.add({
        'localId': exp['id']?.toString() ?? '',
        'type': 'expense',
        'action': 'upsert',
        'data': exp,
        'updatedAt': exp['created_at'] ?? DateTime.now().toIso8601String(),
      });
    }

    final uri = Uri.parse('$serverUrl/sync/push');
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'items': items}),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('فشل رفع البيانات: ${response.statusCode}');
  }

  /// سحب البيانات من السيرفر
  Future<Map<String, dynamic>> pullData(
      String serverUrl, String token, DateTime? lastSync) async {
    final uri = Uri.parse('$serverUrl/sync/pull');
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'lastSyncDate': lastSync?.toIso8601String(),
      }),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('فشل سحب البيانات: ${response.statusCode}');
  }

  /// مزامنة كاملة (رفع ثم سحب)
  Future<String> fullSync(
      String serverUrl, String token, DateTime? lastSync) async {
    final pushResult = await pushData(serverUrl, token);
    final pushed = (pushResult['results'] as List?)?.length ?? 0;

    final pullResult = await pullData(serverUrl, token, lastSync);
    final incomes = (pullResult['incomes'] as List?) ?? [];
    final deductions = (pullResult['deductions'] as List?) ?? [];
    final expenses = (pullResult['expenses'] as List?) ?? [];

    final db = DatabaseHelper.instance;
    for (final item in incomes) {
      final m = Map<String, dynamic>.from(item);
      m.remove('id');
      m.remove('user');
      db.insertIncome(IncomeSource(
        name: m['name'] ?? '',
        amount: (m['amount'] is num) ? (m['amount'] as num).toDouble() : 0.0,
        currency: m['currency'] ?? 'IQD',
        payDay: m['payDay'] ?? m['pay_day'] ?? 1,
        type: m['type'] ?? 'salary',
        createdAt: DateTime.tryParse(m['createdAt'] ?? m['created_at'] ?? ''),
      ));
    }
    for (final item in deductions) {
      final m = Map<String, dynamic>.from(item);
      m.remove('id');
      m.remove('user');
      db.insertDeduction(Deduction(
        name: m['name'] ?? '',
        amount: (m['amount'] is num) ? (m['amount'] as num).toDouble() : 0.0,
        amountType: m['amountType'] ?? m['amount_type'] ?? 'fixed',
        category: m['category'] ?? 'أخرى',
        deductDay: m['deductDay'] ?? m['deduct_day'] ?? 1,
        frequency: m['frequency'] ?? 'monthly',
        createdAt: DateTime.tryParse(m['createdAt'] ?? m['created_at'] ?? ''),
      ));
    }
    for (final item in expenses) {
      final m = Map<String, dynamic>.from(item);
      m.remove('id');
      m.remove('user');
      db.insertExpense(Expense(
        title: m['title'] ?? '',
        amount: (m['amount'] is num) ? (m['amount'] as num).toDouble() : 0.0,
        category: m['category'] ?? 'أخرى',
        date: DateTime.tryParse(m['date'] ?? '') ?? DateTime.now(),
        note: m['note'],
        createdAt: DateTime.tryParse(m['createdAt'] ?? m['created_at'] ?? ''),
      ));
    }

    final pulled = incomes.length + deductions.length + expenses.length;
    return 'تم رفع $pushed عنصر وسحب $pulled عنصر';
  }
}
