import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';

/// Service to update Android/iOS Home Screen Widget with balance data
class HomeWidgetService {
  static const String _appGroupId = 'group.com.flossk.widget';
  static const String _androidWidgetName = 'FlossekWidgetProvider';

  /// Initialize home widget
  static Future<void> initialize() async {
    if (kIsWeb) return;
    await HomeWidget.setAppGroupId(_appGroupId);
  }

  /// Update the widget with latest balance data
  static Future<void> updateWidget({
    required double totalIncome,
    required double totalExpenses,
    required double remaining,
    required String currencySymbol,
  }) async {
    if (kIsWeb) return;
    try {
      await HomeWidget.saveWidgetData('total_income', _formatNum(totalIncome));
      await HomeWidget.saveWidgetData(
          'total_expenses', _formatNum(totalExpenses));
      await HomeWidget.saveWidgetData('remaining', _formatNum(remaining));
      await HomeWidget.saveWidgetData('currency', currencySymbol);
      await HomeWidget.saveWidgetData(
        'last_updated',
        DateTime.now().toIso8601String().substring(11, 16),
      );
      await HomeWidget.updateWidget(
        androidName: _androidWidgetName,
        iOSName: 'FlossekWidget',
      );
    } catch (_) {}
  }

  static String _formatNum(double n) {
    if (n.abs() >= 1000000) {
      return '${(n / 1000000).toStringAsFixed(1)}M';
    }
    if (n.abs() >= 1000) {
      return '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K';
    }
    return n.toStringAsFixed(n.truncateToDouble() == n ? 0 : 1);
  }
}
