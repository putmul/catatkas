import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:catat_kas/config/api_config.dart';
import 'package:catat_kas/models/currency_rate_model.dart';
import 'package:catat_kas/services/currency_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('ApiConfig', () {
    test('latestRatesUri menggunakan IDR secara default', () {
      final uri = ApiConfig.latestRatesUri();

      expect(uri.scheme, 'https');
      expect(uri.toString(), '${ApiConfig.exchangeRateBaseUrl}/IDR');
    });

    test('latestRatesUri menormalkan spasi dan huruf kecil', () {
      final uri = ApiConfig.latestRatesUri('  usd ');

      expect(uri.toString(), '${ApiConfig.exchangeRateBaseUrl}/USD');
    });

    test('latestRatesUri fallback ke IDR jika string kosong', () {
      final uri = ApiConfig.latestRatesUri('   ');

      expect(uri.toString(), '${ApiConfig.exchangeRateBaseUrl}/IDR');
    });
  });

  group('CurrencyService.fetchLatestRates', () {
    test('berhasil mem-parse respons ExchangeRate-API', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'result': 'success',
            'base_code': 'IDR',
            'time_last_update_utc': 'Thu, 10 Dec 2026 00:00:01 +0000',
            'rates': {
              'IDR': 1,
              'USD': 0.000063,
              'EUR': 0.000058,
              'JPY': 0.0096,
            },
          }),
          200,
        );
      });

      final service = CurrencyService(client: client);
      final result = await service.fetchLatestRates();

      expect(requestedUri, ApiConfig.latestRatesUri('IDR'));
      expect(result.baseCode, 'IDR');
      expect(result.lastUpdate, 'Thu, 10 Dec 2026 00:00:01 +0000');
      expect(result.rates['IDR'], 1.0);
      expect(result.rates['USD'], 0.000063);
      expect(result.rates['EUR'], 0.000058);
    });

    test('menambahkan base currency ke rates jika belum disertakan API', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'base': 'IDR',
            'date': '2026-12-10',
            'rates': {'USD': 0.000063},
          }),
          200,
        );
      });

      final service = CurrencyService(client: client);
      final result = await service.fetchLatestRates();

      expect(result.baseCode, 'IDR');
      expect(result.rates['IDR'], 1.0);
      expect(result.rates['USD'], 0.000063);
    });

    test('melempar CurrencyServiceException saat status HTTP bukan 200', () async {
      final client = MockClient((_) async => http.Response('Server Error', 503));
      final service = CurrencyService(client: client);

      await expectLater(
        service.fetchLatestRates(),
        throwsA(
          isA<CurrencyServiceException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.message, 'message', contains('503')),
        ),
      );
    });

    test('melempar CurrencyServiceException saat API mengembalikan result error', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'result': 'error',
            'error-type': 'unsupported-code',
          }),
          200,
        );
      });

      final service = CurrencyService(client: client);

      await expectLater(
        service.fetchLatestRates(baseCurrency: 'XXX'),
        throwsA(
          isA<CurrencyServiceException>().having(
            (e) => e.message,
            'message',
            contains('unsupported-code'),
          ),
        ),
      );
    });

    test('melempar CurrencyServiceException saat JSON tidak valid', () async {
      final client = MockClient((_) async => http.Response('not-json', 200));
      final service = CurrencyService(client: client);

      await expectLater(
        service.fetchLatestRates(),
        throwsA(isA<CurrencyServiceException>()),
      );
    });

    test('melempar CurrencyServiceException saat rates kosong', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'base_code': 'IDR',
            'time_last_update_utc': '2026-12-10',
            'rates': <String, dynamic>{},
          }),
          200,
        );
      });

      final service = CurrencyService(client: client);

      await expectLater(
        service.fetchLatestRates(),
        throwsA(isA<CurrencyServiceException>()),
      );
    });

    test('melempar CurrencyServiceException saat request timeout', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });

      final service = CurrencyService(
        client: client,
        timeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        service.fetchLatestRates(),
        throwsA(
          isA<CurrencyServiceException>().having(
            (e) => e.cause,
            'cause',
            isA<TimeoutException>(),
          ),
        ),
      );
    });

    test('melempar CurrencyServiceException saat tidak ada koneksi internet', () async {
      final client = MockClient((_) async {
        throw const SocketException('Failed host lookup');
      });

      final service = CurrencyService(client: client);

      await expectLater(
        service.fetchLatestRates(),
        throwsA(
          isA<CurrencyServiceException>().having(
            (e) => e.cause,
            'cause',
            isA<SocketException>(),
          ),
        ),
      );
    });
  });

  group('CurrencyService.convert', () {
    const sampleRates = CurrencyRateModel(
      baseCode: 'IDR',
      lastUpdate: '2026-12-10',
      rates: {
        'IDR': 1.0,
        'USD': 0.0000625, // 1 USD = 16.000 IDR
        'EUR': 0.00005, // 1 EUR = 20.000 IDR
      },
    );

    test('mengonversi dari mata uang dasar ke target', () {
      final usd = CurrencyService.convert(
        amount: 160000,
        fromCurrency: 'IDR',
        toCurrency: 'USD',
        rateData: sampleRates,
      );

      expect(usd, closeTo(10.0, 0.0001));
    });

    test('mengonversi dari target ke mata uang dasar', () {
      final idr = CurrencyService.convert(
        amount: 10,
        fromCurrency: 'USD',
        toCurrency: 'IDR',
        rateData: sampleRates,
      );

      expect(idr, closeTo(160000.0, 0.01));
    });

    test('mengonversi silang antar dua mata uang non-dasar', () {
      final eur = CurrencyService.convert(
        amount: 10,
        fromCurrency: 'USD',
        toCurrency: 'EUR',
        rateData: sampleRates,
      );

      expect(eur, closeTo(8.0, 0.0001));
    });

    test('mengembalikan nominal asli jika mata uang sama', () {
      final same = CurrencyService.convert(
        amount: 50000,
        fromCurrency: 'idr',
        toCurrency: 'IDR',
        rateData: sampleRates,
      );

      expect(same, 50000);
    });

    test('melempar ArgumentError jika nominal negatif', () {
      expect(
        () => CurrencyService.convert(
          amount: -100,
          fromCurrency: 'IDR',
          toCurrency: 'USD',
          rateData: sampleRates,
        ),
        throwsArgumentError,
      );
    });

    test('melempar CurrencyServiceException jika kode mata uang tidak ada', () {
      expect(
        () => CurrencyService.convert(
          amount: 10000,
          fromCurrency: 'IDR',
          toCurrency: 'ZZZ',
          rateData: sampleRates,
        ),
        throwsA(isA<CurrencyServiceException>()),
      );
    });
  });
}
