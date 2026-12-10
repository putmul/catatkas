import 'package:catat_kas/models/currency_rate_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyRateModel', () {
    test('fromJson membaca key ExchangeRate-API dan rate int jadi double', () {
      final model = CurrencyRateModel.fromJson({
        'base_code': 'IDR',
        'time_last_update_utc': 'Thu, 10 Dec 2026 00:00:01 +0000',
        'rates': {'USD': 0.000063, 'JPY': 1, 'EUR': 0.000058},
      });

      expect(model.baseCode, 'IDR');
      expect(model.lastUpdate, 'Thu, 10 Dec 2026 00:00:01 +0000');
      expect(model.rates['USD'], 0.000063);
      expect(model.rates['JPY'], 1.0);
      expect(model.rates['JPY'], isA<double>());
    });

    test('fromJson membaca key Frankfurter', () {
      final model = CurrencyRateModel.fromJson({
        'base': 'IDR',
        'date': '2026-12-10',
        'rates': {'USD': 0.000063},
      });

      expect(model.baseCode, 'IDR');
      expect(model.lastUpdate, '2026-12-10');
      expect(model.rates['USD'], 0.000063);
    });

    test('round-trip json konsisten', () {
      const model = CurrencyRateModel(
        baseCode: 'IDR',
        lastUpdate: '2026-12-10',
        rates: {'USD': 0.000063},
      );

      final json = model.toJson();

      expect(json['base_code'], 'IDR');
      expect(json['time_last_update_utc'], '2026-12-10');
      expect(CurrencyRateModel.fromJson(json).toMap(), json);
    });
  });
}
