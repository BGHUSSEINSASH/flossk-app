import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/achievement.dart';

class SettingsProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;
  String _currency = 'IQD';
  String _currencySymbol = 'ع.د';
  bool _notificationsEnabled = true;
  double _dailySpendingLimit = 0;
  bool _autoDarkMode = false;
  String _themePreset = 'default';
  bool _simplicityMode = false;
  List<Achievement> _achievements = [];
  int _voiceUsageCount = 0;
  int _streakDays = 0;
  String _lastRecordDate = '';

  // App Lock
  bool _appLockEnabled = false;
  String _appLockPIN = '';
  bool _biometricEnabled = false;
  int _autoLockMinutes = 1; // 0 = instant, 1, 5, 15
  bool _privacyMode = false; // hide amounts in task switcher

  // Cloud Sync
  bool _cloudSyncEnabled = false;
  String _syncServerUrl = '';
  String _syncToken = '';
  String _syncEmail = '';
  DateTime? _lastSyncDate;

  ThemeMode get themeMode {
    if (_autoDarkMode) {
      final hour = DateTime.now().hour;
      return (hour >= 20 || hour < 6) ? ThemeMode.dark : ThemeMode.light;
    }
    return _themeMode;
  }

  ThemeMode get rawThemeMode => _themeMode;
  String get currency => _currency;
  String get currencySymbol => _currencySymbol;
  bool get notificationsEnabled => _notificationsEnabled;
  double get dailySpendingLimit => _dailySpendingLimit;
  bool get autoDarkMode => _autoDarkMode;
  String get themePreset => _themePreset;
  bool get simplicityMode => _simplicityMode;
  List<Achievement> get achievements => _achievements;
  List<Achievement> get unlockedAchievements =>
      _achievements.where((a) => a.isUnlocked).toList();
  int get voiceUsageCount => _voiceUsageCount;
  int get streakDays => _streakDays;

  // App Lock Getters
  bool get appLockEnabled => _appLockEnabled;
  String get appLockPIN => _appLockPIN;
  bool get biometricEnabled => _biometricEnabled;
  int get autoLockMinutes => _autoLockMinutes;
  bool get privacyMode => _privacyMode;

  // Cloud Sync Getters
  bool get cloudSyncEnabled => _cloudSyncEnabled;
  String get syncServerUrl => _syncServerUrl;
  String get syncToken => _syncToken;
  String get syncEmail => _syncEmail;
  DateTime? get lastSyncDate => _lastSyncDate;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString('theme_mode') ?? 'light';
    _themeMode = theme == 'dark'
        ? ThemeMode.dark
        : theme == 'system'
            ? ThemeMode.system
            : ThemeMode.light;
    _currency = prefs.getString('currency') ?? 'IQD';
    _currencySymbol = prefs.getString('currency_symbol') ?? 'ع.د';
    _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    _dailySpendingLimit = prefs.getDouble('daily_spending_limit') ?? 0;
    _autoDarkMode = prefs.getBool('auto_dark_mode') ?? false;
    _themePreset = prefs.getString('theme_preset') ?? 'default';
    _simplicityMode = prefs.getBool('simplicity_mode') ?? false;
    _voiceUsageCount = prefs.getInt('voice_usage_count') ?? 0;
    _streakDays = prefs.getInt('streak_days') ?? 0;
    _lastRecordDate = prefs.getString('last_record_date') ?? '';
    _appLockEnabled = prefs.getBool('app_lock_enabled') ?? false;
    _appLockPIN = prefs.getString('app_lock_pin') ?? '';
    _biometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    _autoLockMinutes = prefs.getInt('auto_lock_minutes') ?? 1;
    _privacyMode = prefs.getBool('privacy_mode') ?? false;
    _cloudSyncEnabled = prefs.getBool('cloud_sync_enabled') ?? false;
    _syncServerUrl = prefs.getString('sync_server_url') ?? '';
    _syncToken = prefs.getString('sync_token') ?? '';
    _syncEmail = prefs.getString('sync_email') ?? '';
    final syncDateStr = prefs.getString('last_sync_date');
    _lastSyncDate = syncDateStr != null ? DateTime.tryParse(syncDateStr) : null;
    _loadAchievements(prefs);
    notifyListeners();
  }

  void _loadAchievements(SharedPreferences prefs) {
    _achievements = Achievement.allAchievements;
    final savedJson = prefs.getString('achievements');
    if (savedJson != null) {
      final saved = jsonDecode(savedJson) as Map<String, dynamic>;
      for (var i = 0; i < _achievements.length; i++) {
        final a = _achievements[i];
        if (saved.containsKey(a.id)) {
          final s = saved[a.id] as Map<String, dynamic>;
          _achievements[i] = Achievement.fromSaved(s, a);
        }
      }
    }
  }

  Future<void> _saveAchievements() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    for (final a in _achievements) {
      map[a.id] = a.toMap();
    }
    await prefs.setString('achievements', jsonEncode(map));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    final key = mode == ThemeMode.dark
        ? 'dark'
        : mode == ThemeMode.system
            ? 'system'
            : 'light';
    await prefs.setString('theme_mode', key);
    notifyListeners();
  }

  Future<void> setCurrency(String currency, String symbol) async {
    _currency = currency;
    _currencySymbol = symbol;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', currency);
    await prefs.setString('currency_symbol', symbol);
    notifyListeners();
  }

  Future<void> setNotifications(bool enabled) async {
    _notificationsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', enabled);
    notifyListeners();
  }

  Future<void> setDailySpendingLimit(double limit) async {
    _dailySpendingLimit = limit;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('daily_spending_limit', limit);
    notifyListeners();
  }

  Future<void> setAutoDarkMode(bool enabled) async {
    _autoDarkMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_dark_mode', enabled);
    notifyListeners();
  }

  Future<void> setThemePreset(String preset) async {
    _themePreset = preset;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_preset', preset);
    notifyListeners();
  }

  Future<void> setSimplicityMode(bool enabled) async {
    _simplicityMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('simplicity_mode', enabled);
    notifyListeners();
  }

  /// Track a voice assistant usage
  Future<void> incrementVoiceUsage() async {
    _voiceUsageCount++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('voice_usage_count', _voiceUsageCount);
    checkAchievement('voice_master', _voiceUsageCount);
  }

  /// Update streak when user records expenses
  Future<void> recordActivity() async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (_lastRecordDate == today) return;
    final prefs = await SharedPreferences.getInstance();
    // Check if yesterday was recorded
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayStr = yesterday.toIso8601String().substring(0, 10);
    if (_lastRecordDate == yesterdayStr) {
      _streakDays++;
    } else {
      _streakDays = 1;
    }
    _lastRecordDate = today;
    await prefs.setInt('streak_days', _streakDays);
    await prefs.setString('last_record_date', _lastRecordDate);
    checkAchievement('streak_7', _streakDays);
    checkAchievement('streak_30', _streakDays);
    notifyListeners();
  }

  /// Check and unlock an achievement
  Achievement? checkAchievement(String id, int value) {
    final idx = _achievements.indexWhere((a) => a.id == id);
    if (idx == -1) return null;
    final a = _achievements[idx];
    if (a.isUnlocked) return null;
    a.currentValue = value;
    if (value >= a.targetValue) {
      _achievements[idx] = a.copyWith(
        currentValue: value,
        isUnlocked: true,
        unlockedAt: DateTime.now(),
      );
      _saveAchievements();
      notifyListeners();
      return _achievements[idx];
    }
    _achievements[idx] = a.copyWith(currentValue: value);
    _saveAchievements();
    return null;
  }

  static List<Map<String, String>> get themePresets => [
        {'id': 'default', 'name': 'الافتراضي', 'icon': '🎨'},
        {'id': 'kurdistan', 'name': 'كردستان', 'icon': '🏔️'},
        {'id': 'basra', 'name': 'البصرة', 'icon': '🌴'},
        {'id': 'baghdad', 'name': 'بغداد', 'icon': '🕌'},
        {'id': 'najaf', 'name': 'النجف', 'icon': '✨'},
        {'id': 'mosul', 'name': 'الموصل', 'icon': '🏛️'},
      ];

  // ─── App Lock Methods ─────────────────────────────────────────────────────

  Future<void> setAppLockEnabled(bool enabled) async {
    _appLockEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('app_lock_enabled', enabled);
    notifyListeners();
  }

  Future<void> setAppLockPIN(String pin) async {
    _appLockPIN = pin;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lock_pin', pin);
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', enabled);
    notifyListeners();
  }

  Future<void> setAutoLockMinutes(int minutes) async {
    _autoLockMinutes = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('auto_lock_minutes', minutes);
    notifyListeners();
  }

  Future<void> setPrivacyMode(bool enabled) async {
    _privacyMode = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('privacy_mode', enabled);
    notifyListeners();
  }

  bool verifyPIN(String pin) => _appLockPIN == pin;

  // ─── Cloud Sync Methods ───────────────────────────────────────────────────

  Future<void> setCloudSyncEnabled(bool enabled) async {
    _cloudSyncEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('cloud_sync_enabled', enabled);
    notifyListeners();
  }

  Future<void> setSyncCredentials({
    required String serverUrl,
    required String token,
    required String email,
  }) async {
    _syncServerUrl = serverUrl;
    _syncToken = token;
    _syncEmail = email;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sync_server_url', serverUrl);
    await prefs.setString('sync_token', token);
    await prefs.setString('sync_email', email);
    notifyListeners();
  }

  Future<void> updateLastSyncDate() async {
    _lastSyncDate = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_sync_date', _lastSyncDate!.toIso8601String());
    notifyListeners();
  }

  Future<void> clearSyncData() async {
    _cloudSyncEnabled = false;
    _syncServerUrl = '';
    _syncToken = '';
    _syncEmail = '';
    _lastSyncDate = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cloud_sync_enabled');
    await prefs.remove('sync_server_url');
    await prefs.remove('sync_token');
    await prefs.remove('sync_email');
    await prefs.remove('last_sync_date');
    notifyListeners();
  }

  static List<Map<String, String>> get supportedCurrencies => [
        {'code': 'IQD', 'symbol': 'ع.د', 'name': 'الدينار العراقي'},
        {'code': 'SAR', 'symbol': 'ر.س', 'name': 'الريال السعودي'},
        {'code': 'AED', 'symbol': 'د.إ', 'name': 'الدرهم الإماراتي'},
        {'code': 'KWD', 'symbol': 'د.ك', 'name': 'الدينار الكويتي'},
        {'code': 'USD', 'symbol': '\$', 'name': 'الدولار الأمريكي'},
        {'code': 'EUR', 'symbol': '€', 'name': 'اليورو'},
        {'code': 'EGP', 'symbol': 'ج.م', 'name': 'الجنيه المصري'},
        {'code': 'JOD', 'symbol': 'د.أ', 'name': 'الدينار الأردني'},
        {'code': 'QAR', 'symbol': 'ر.ق', 'name': 'الريال القطري'},
        {'code': 'BHD', 'symbol': 'د.ب', 'name': 'الدينار البحريني'},
        {'code': 'OMR', 'symbol': 'ر.ع', 'name': 'الريال العماني'},
      ];
}
