abstract final class ApiConfig {
  /// Base URL HTTPS gratis tanpa API key (Open ExchangeRate-API v6).
  /// Mengembalikan format JSON dengan key `base_code`, `time_last_update_utc`,
  /// dan `rates` yang selaras dengan [CurrencyRateModel].
  static const String exchangeRateBaseUrl = 'https://open.er-api.com/v6/latest';

  /// Mata uang dasar default aplikasi sesuai PRD Bagian 2D.
  static const String defaultBaseCurrency = 'IDR';

  /// Batas waktu tunggu permintaan HTTP sesuai PRD Bagian 6.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// Daftar kode mata uang ISO 4217 populer yang ditampilkan pada halaman kurs.
  static const List<String> featuredCurrencies = [
    'USD',
    'EUR',
    'JPY',
    'SGD',
    'MYR',
    'GBP',
    'AUD',
    'KRW',
    'CNY',
  ];

  /// Membangun URI endpoint kurs terbaru untuk [baseCurrency] (default `IDR`).
  static Uri latestRatesUri([String baseCurrency = defaultBaseCurrency]) {
    final normalized = baseCurrency.trim().toUpperCase();
    final code = normalized.isEmpty ? defaultBaseCurrency : normalized;
    return Uri.parse('$exchangeRateBaseUrl/${Uri.encodeComponent(code)}');
  }
}
