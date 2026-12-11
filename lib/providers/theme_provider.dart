import 'package:flutter/material.dart';

import '../services/prefs_service.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._prefsService);

  final PrefsService _prefsService;
  ThemeMode _themeMode = ThemeMode.light;
  String _defaultCurrency = 'IDR';

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get defaultCurrency => _defaultCurrency;

  Future<void> loadPreferences() async {
    final darkMode = await _prefsService.isDarkMode;
    _defaultCurrency = await _prefsService.defaultCurrency;
    _themeMode = darkMode ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    await _prefsService.setDarkMode(enabled);
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setDefaultCurrency(String currencyCode) async {
    await _prefsService.setDefaultCurrency(currencyCode);
    _defaultCurrency = currencyCode;
    notifyListeners();
  }
}
