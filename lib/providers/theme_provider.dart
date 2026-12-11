import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/currency_rate_model.dart';
import '../services/currency_service.dart';
import '../services/prefs_service.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._prefsService, {CurrencyService? currencyService})
    : _currencyService = currencyService ?? CurrencyService();

  final PrefsService _prefsService;
  final CurrencyService _currencyService;
  ThemeMode _themeMode = ThemeMode.light;
  String _defaultCurrency = 'IDR';
  CurrencyRateModel? _rateData;
  bool _isLoadingRates = false;
  String? _rateError;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get defaultCurrency => _defaultCurrency;
  String get displayCurrencyCode =>
      rateFor(_defaultCurrency) == null ? 'IDR' : _defaultCurrency;
  bool get isLoadingRates => _isLoadingRates;
  String? get rateError => _rateError;

  double? rateFor(String currencyCode) {
    final code = currencyCode.trim().toUpperCase();
    if (code == 'IDR') return 1;
    final rate = _rateData?.rates[code];
    if (rate == null || !rate.isFinite || rate <= 0) return null;
    return rate;
  }

  double? get displayExchangeRate => rateFor(displayCurrencyCode);

  Future<void> loadPreferences() async {
    final darkMode = await _prefsService.isDarkMode;
    _defaultCurrency = await _prefsService.defaultCurrency;
    _themeMode = darkMode ? ThemeMode.dark : ThemeMode.light;
    final cachedRates = await _prefsService.cachedCurrencyRates;
    if (cachedRates != null) {
      try {
        _rateData = CurrencyRateModel.fromJson(
          jsonDecode(cachedRates) as Map<String, dynamic>,
        );
      } catch (_) {
        _rateData = null;
      }
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    await _prefsService.setDarkMode(enabled);
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<bool> setDefaultCurrency(String currencyCode) async {
    final normalizedCode = currencyCode.trim().toUpperCase();
    if (rateFor(normalizedCode) == null) return false;
    await _prefsService.setDefaultCurrency(currencyCode);
    _defaultCurrency = normalizedCode;
    notifyListeners();
    return true;
  }

  Future<void> refreshRates() async {
    _isLoadingRates = true;
    notifyListeners();
    try {
      final rates = await _currencyService.fetchLatestRates(
        baseCurrency: 'IDR',
      );
      _rateData = rates;
      await _prefsService.setCachedCurrencyRates(jsonEncode(rates.toJson()));
      _rateError = null;
    } catch (_) {
      _rateError = 'Kurs terbaru tidak tersedia. Menggunakan kurs tersimpan.';
    } finally {
      _isLoadingRates = false;
      notifyListeners();
    }
  }
}
