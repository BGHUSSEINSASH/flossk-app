import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/finance_provider.dart';
import 'providers/settings_provider.dart';
import 'core/database/database_helper.dart';
import 'core/services/home_widget_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    await DatabaseHelper.instance.database;
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await HomeWidgetService.initialize();
  }

  if (!kIsWeb) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()..loadData()),
      ],
      child: const FlossekApp(),
    ),
  );
}
