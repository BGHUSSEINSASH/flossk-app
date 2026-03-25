import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFmt = NumberFormat('#,##0.00', 'ar');

  static String currency(double amount, {String symbol = 'ر.س'}) {
    return '${_currencyFmt.format(amount)} $symbol';
  }

  static String currencyCompact(double amount, {String symbol = 'ر.س'}) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)} م $symbol';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)} ك $symbol';
    }
    return '${_currencyFmt.format(amount)} $symbol';
  }

  static String date(DateTime dt) {
    return DateFormat('dd/MM/yyyy', 'ar').format(dt);
  }

  static String dateTime(DateTime dt) {
    return DateFormat('dd/MM/yyyy – HH:mm', 'ar').format(dt);
  }

  static String monthYear(DateTime dt) {
    return DateFormat('MMMM yyyy', 'ar').format(dt);
  }

  static String monthName(int month) {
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
      'ديسمبر',
    ];
    return months[month - 1];
  }

  static String percentage(double value) {
    return '${value.toStringAsFixed(1)}%';
  }

  static String relativeDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return 'اليوم';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} أيام';
    return date(dt);
  }
}
