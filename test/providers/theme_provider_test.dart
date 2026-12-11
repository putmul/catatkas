import 'dart:convert';

import 'package:catat_kas/providers/theme_provider.dart';
import 'package:catat_kas/services/currency_service.dart';
import 'package:catat_kas/services/prefs_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('mata uang pilihan tersimpan dan dimuat kembali', () async {
    final service = CurrencyService(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'result': 'success',
            'base_code': 'IDR',
            'time_last_update_utc': '2026-12-10',
            'rates': {'IDR': 1, 'USD': 0.000054, 'EUR': 0.00005},
          }),
          200,
        );
      }),
    );
    final provider = ThemeProvider(PrefsService(), currencyService: service);
    await provider.loadPreferences();
    expect(provider.defaultCurrency, 'IDR');
    await provider.refreshRates();

    expect(await provider.setDefaultCurrency('USD'), isTrue);
    expect(provider.defaultCurrency, 'USD');
    expect(provider.displayExchangeRate, 0.000054);

    final restoredProvider = ThemeProvider(PrefsService());
    await restoredProvider.loadPreferences();
    expect(restoredProvider.defaultCurrency, 'USD');
    expect(restoredProvider.displayExchangeRate, 0.000054);
  });
}
