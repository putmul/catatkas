import 'package:intl/intl.dart';

abstract final class CurrencyFormatter {
  static const List<String> _monthsShortId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthsFullId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const Map<String, String> _currencySymbols = {
    'IDR': 'Rp ',
    'USD': r'$ ',
    'EUR': '€ ',
    'JPY': '¥ ',
    'SGD': r'S$ ',
    'MYR': 'RM ',
    'GBP': '£ ',
    'AUD': r'A$ ',
    'KRW': '₩ ',
    'CNY': 'CN¥ ',
  };

  static const Map<String, String> _currencyNames = {
    'IDR': 'Rupiah Indonesia',
    'USD': 'Dolar Amerika Serikat',
    'EUR': 'Euro',
    'JPY': 'Yen Jepang',
    'SGD': 'Dolar Singapura',
    'MYR': 'Ringgit Malaysia',
    'GBP': 'Pound Sterling',
    'AUD': 'Dolar Australia',
    'KRW': 'Won Korea Selatan',
    'CNY': 'Yuan Tiongkok',
  };

  static const Set<String> _zeroDecimalCurrencies = {'IDR', 'JPY', 'KRW'};

  /// Mengembalikan simbol untuk kode mata uang ISO 4217.
  static String currencySymbol(String currencyCode) {
    final code = currencyCode.trim().toUpperCase();
    return _currencySymbols[code] ?? '$code ';
  }

  /// Mengembalikan nama bahasa Indonesia untuk kode mata uang populer.
  static String currencyName(String currencyCode) {
    final code = currencyCode.trim().toUpperCase();
    return _currencyNames[code] ?? code;
  }

  /// Memformat nominal ke format Rupiah Indonesia, misal `Rp 50.000`.
  static String formatRupiah(num amount, {bool showSign = false}) {
    return formatCurrency(
      amount,
      currencyCode: 'IDR',
      decimalDigits: 0,
      showSign: showSign,
    );
  }

  /// Memformat nominal berdasarkan kode mata uang ISO 4217 (`IDR`, `USD`, `EUR`, dll).
  static String formatCurrency(
    num amount, {
    String currencyCode = 'IDR',
    int? decimalDigits,
    bool showSign = false,
  }) {
    final code = currencyCode.trim().toUpperCase();
    final effectiveCode = code.isEmpty ? 'IDR' : code;
    final digits =
        decimalDigits ?? (_zeroDecimalCurrencies.contains(effectiveCode) ? 0 : 2);
    final symbol = currencySymbol(effectiveCode);

    final normalizedAmount = amount == 0 ? 0 : amount;
    final isNegative = normalizedAmount < 0;
    final absValue = normalizedAmount.abs();

    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: symbol,
      decimalDigits: digits,
    );
    final formattedAbs = formatter.format(absValue);

    if (isNegative) {
      return '-$formattedAbs';
    }
    if (showSign && normalizedAmount > 0) {
      return '+$formattedAbs';
    }
    return formattedAbs;
  }

  /// Memformat nominal transaksi dengan prefix `+` (pemasukan) atau `-` (pengeluaran).
  static String formatTransactionAmount(
    num amount, {
    required bool isIncome,
    String currencyCode = 'IDR',
  }) {
    final absValue = amount.abs();
    final formatted = formatCurrency(absValue, currencyCode: currencyCode);
    return isIncome ? '+$formatted' : '-$formatted';
  }

  /// Memformat nilai tukar kurs dengan presisi adaptif agar nilai kecil
  /// (misal 1 IDR -> 0,000063 USD) tidak terpotong menjadi nol.
  static String formatExchangeRate(double rate) {
    if (rate == 0) {
      return '0';
    }
    final absRate = rate.abs();
    final int maxDecimals;
    if (absRate < 0.001) {
      maxDecimals = 6;
    } else if (absRate < 1) {
      maxDecimals = 4;
    } else {
      maxDecimals = 2;
    }

    final formatter = NumberFormat.decimalPatternDigits(
      locale: 'id_ID',
      decimalDigits: maxDecimals,
    );
    return formatter.format(rate);
  }

  /// Format tanggal ringkas Indonesia: `10 Des 2026`.
  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsShortId[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Format tanggal lengkap Indonesia: `10 Desember 2026`.
  static String formatFullDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsFullId[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Format tanggal numerik: `10/12/2026`.
  static String formatShortDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// Format label bulan dan tahun Indonesia: `Desember 2026`.
  static String formatMonthYear(int month, int year) {
    if (month < 1 || month > 12) {
      throw RangeError.range(month, 1, 12, 'month');
    }
    return '${_monthsFullId[month - 1]} $year';
  }

  /// Memformat string tanggal pembaruan dari API kurs (ISO-8601 atau RFC-1123)
  /// menjadi format tanggal yang mudah dibaca.
  static String formatApiLastUpdate(String rawDate) {
    final trimmed = rawDate.trim();
    if (trimmed.isEmpty) {
      return '-';
    }

    final isoParsed = DateTime.tryParse(trimmed);
    if (isoParsed != null) {
      return formatDate(isoParsed.toLocal());
    }

    // Format RFC-1123 dari ExchangeRate-API: "Thu, 10 Dec 2026 00:00:01 +0000"
    final rfcMatch = RegExp(
      r'^[A-Za-z]{3},\s+(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})',
    ).firstMatch(trimmed);
    if (rfcMatch != null) {
      const englishMonths = {
        'Jan': 1,
        'Feb': 2,
        'Mar': 3,
        'Apr': 4,
        'May': 5,
        'Jun': 6,
        'Jul': 7,
        'Aug': 8,
        'Sep': 9,
        'Oct': 10,
        'Nov': 11,
        'Dec': 12,
      };
      final day = int.tryParse(rfcMatch.group(1)!);
      final month = englishMonths[rfcMatch.group(2)!];
      final year = int.tryParse(rfcMatch.group(3)!);
      if (day != null && month != null && year != null) {
        return formatDate(DateTime(year, month, day));
      }
    }

    return trimmed;
  }
}
