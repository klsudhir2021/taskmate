// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const _kThemeMode = 'theme_mode';
  static const _kAiQueriesUsed = 'ai_queries_used';
  static const _kAiQueriesDate = 'ai_queries_date';

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  int _aiQueriesUsedToday = 0;
  int get aiQueriesUsedToday => _aiQueriesUsedToday;

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final mode = _prefs.getString(_kThemeMode) ?? 'system';
    _themeMode = switch (mode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    await _refreshAiCounter();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setString(_kThemeMode, mode.name);
    notifyListeners();
  }

  Future<void> _refreshAiCounter() async {
    final today = DateTime.now().toIso8601String().split('T').first;
    final stored = _prefs.getString(_kAiQueriesDate);
    if (stored != today) {
      await _prefs.setString(_kAiQueriesDate, today);
      await _prefs.setInt(_kAiQueriesUsed, 0);
      _aiQueriesUsedToday = 0;
    } else {
      _aiQueriesUsedToday = _prefs.getInt(_kAiQueriesUsed) ?? 0;
    }
  }

  Future<void> incrementAiQueries() async {
    await _refreshAiCounter();
    _aiQueriesUsedToday += 1;
    await _prefs.setInt(_kAiQueriesUsed, _aiQueriesUsedToday);
    notifyListeners();
  }
}
