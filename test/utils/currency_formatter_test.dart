import 'package:catat_kas/utils/currency_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter - nominal', () {
    test('formatRupiah memformat positif, nol, negatif, dan tanda plus', () {
      expect(CurrencyFormatter.formatRupiah(50000), 'Rp 50.000');
      expect(CurrencyFormatter.formatRupiah(0), 'Rp 0');
      expect(CurrencyFormatter.formatRupiah(-25000), '-Rp 25.000');
      expect(
        CurrencyFormatter.formatRupiah(150000, showSign: true),
        '+Rp 150.000',
      );
      expect(CurrencyFormatter.formatRupiah(0, showSign: true), 'Rp 0');
    });

    test('formatCurrency mendukung berbagai kode ISO 4217', () {
      expect(
        CurrencyFormatter.formatCurrency(1250.5, currencyCode: 'USD'),
        r'$ 1.250,50',
      );
      expect(
        CurrencyFormatter.formatCurrency(99.9, currencyCode: 'eur'),
        '€ 99,90',
      );
      expect(
        CurrencyFormatter.formatCurrency(1500, currencyCode: 'JPY'),
        '¥ 1.500',
      );
      expect(
        CurrencyFormatter.formatCurrency(42, currencyCode: 'CHF'),
        'CHF 42,00',
      );
    });

    test('formatTransactionAmount memberi prefix sesuai tipe transaksi', () {
      expect(
        CurrencyFormatter.formatTransactionAmount(500000, isIncome: true),
        '+Rp 500.000',
      );
      expect(
        CurrencyFormatter.formatTransactionAmount(25000, isIncome: false),
        '-Rp 25.000',
      );
    });

    test('formatExchangeRate menyesuaikan presisi desimal secara adaptif', () {
      expect(CurrencyFormatter.formatExchangeRate(0.000063), '0,000063');
      expect(CurrencyFormatter.formatExchangeRate(0.0582), '0,0582');
      expect(CurrencyFormatter.formatExchangeRate(16250.5), '16.250,50');
      expect(CurrencyFormatter.formatExchangeRate(0), '0');
    });

    test('currencySymbol dan currencyName mengembalikan label yang sesuai', () {
      expect(CurrencyFormatter.currencySymbol('IDR'), 'Rp ');
      expect(CurrencyFormatter.currencySymbol('usd'), r'$ ');
      expect(CurrencyFormatter.currencySymbol('XYZ'), 'XYZ ');
      expect(CurrencyFormatter.currencyName('IDR'), 'Rupiah Indonesia');
      expect(CurrencyFormatter.currencyName('USD'), 'Dolar Amerika Serikat');
      expect(CurrencyFormatter.currencyName('XYZ'), 'XYZ');
    });
  });

  group('CurrencyFormatter - tanggal', () {
    test('formatDate, formatFullDate, dan formatShortDate konsisten', () {
      final date = DateTime(2026, 12, 5);

      expect(CurrencyFormatter.formatDate(date), '05 Des 2026');
      expect(CurrencyFormatter.formatFullDate(date), '05 Desember 2026');
      expect(CurrencyFormatter.formatShortDate(date), '05/12/2026');
    });

    test('formatMonthYear memformat bulan Indonesia dan menolak bulan invalid', () {
      expect(CurrencyFormatter.formatMonthYear(1, 2026), 'Januari 2026');
      expect(CurrencyFormatter.formatMonthYear(12, 2026), 'Desember 2026');
      expect(() => CurrencyFormatter.formatMonthYear(0, 2026), throwsRangeError);
      expect(
        () => CurrencyFormatter.formatMonthYear(13, 2026),
        throwsRangeError,
      );
    });

    test('formatApiLastUpdate menangani ISO-8601, RFC-1123, dan fallback', () {
      expect(
        CurrencyFormatter.formatApiLastUpdate('2026-12-10'),
        '10 Des 2026',
      );
      expect(
        CurrencyFormatter.formatApiLastUpdate(
          'Thu, 10 Dec 2026 00:00:01 +0000',
        ),
        '10 Des 2026',
      );
      expect(CurrencyFormatter.formatApiLastUpdate(''), '-');
      expect(
        CurrencyFormatter.formatApiLastUpdate('Unknown Format'),
        'Unknown Format',
      );
    });
  });
}
