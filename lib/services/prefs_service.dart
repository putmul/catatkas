import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  static const _darkModeKey = 'dark_mode';
  static const _currencyKey = 'default_currency';

  Future<bool> get isDarkMode async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, enabled);
  }

  Future<String> get defaultCurrency async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currencyKey) ?? 'IDR';
  }

  Future<void> setDefaultCurrency(String currencyCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, currencyCode);
  }
}
