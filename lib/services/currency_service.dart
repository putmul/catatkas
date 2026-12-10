import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/currency_rate_model.dart';

class CurrencyServiceException implements Exception {
  const CurrencyServiceException(
    this.message, {
    this.statusCode,
    this.cause,
  });

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => message;
}

class CurrencyService {
  CurrencyService({
    this._client,
    Duration? timeout,
  }) : _timeout = timeout ?? ApiConfig.requestTimeout;

  final http.Client? _client;
  final Duration _timeout;

  static const Map<String, String> _headers = {
    'Accept': 'application/json',
  };

  /// Mengambil data kurs terbaru dari REST API HTTPS dengan proteksi timeout
  /// dan penanganan error yang aman.
  Future<CurrencyRateModel> fetchLatestRates({
    String baseCurrency = ApiConfig.defaultBaseCurrency,
  }) async {
    final uri = ApiConfig.latestRatesUri(baseCurrency);

    try {
      final response = await (_client != null
              ? _client.get(uri, headers: _headers)
              : http.get(uri, headers: _headers))
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw CurrencyServiceException(
          'Gagal memuat data kurs (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const CurrencyServiceException(
          'Format data kurs dari server tidak valid.',
        );
      }

      if (decoded['result'] == 'error') {
        final errorType = decoded['error-type']?.toString();
        throw CurrencyServiceException(
          errorType != null && errorType.isNotEmpty
              ? 'Server kurs mengembalikan kesalahan ($errorType).'
              : 'Server kurs mengembalikan kesalahan.',
        );
      }

      final model = CurrencyRateModel.fromJson(decoded);
      if (model.rates.isEmpty) {
        throw const CurrencyServiceException('Data kurs tidak tersedia.');
      }

      final normalizedBase = model.baseCode.trim().toUpperCase();
      if (!model.rates.containsKey(normalizedBase)) {
        return CurrencyRateModel(
          baseCode: normalizedBase,
          lastUpdate: model.lastUpdate,
          rates: {
            normalizedBase: 1.0,
            ...model.rates,
          },
        );
      }

      return model;
    } on CurrencyServiceException {
      rethrow;
    } on TimeoutException catch (e) {
      throw CurrencyServiceException(
        'Permintaan melebihi batas waktu (${_timeout.inSeconds} detik). '
        'Periksa koneksi internet Anda.',
        cause: e,
      );
    } on SocketException catch (e) {
      throw CurrencyServiceException(
        'Tidak dapat terhubung ke server kurs. '
        'Periksa koneksi internet Anda.',
        cause: e,
      );
    } on http.ClientException catch (e) {
      throw CurrencyServiceException(
        'Gagal terhubung ke layanan kurs. '
        'Periksa koneksi internet Anda.',
        cause: e,
      );
    } on FormatException catch (e) {
      throw CurrencyServiceException(
        'Format data kurs dari server tidak valid.',
        cause: e,
      );
    } catch (e) {
      throw CurrencyServiceException(
        'Terjadi kesalahan saat memproses data kurs.',
        cause: e,
      );
    }
  }

  /// Mengonversi [amount] dari [fromCurrency] ke [toCurrency] menggunakan
  /// [rateData] yang telah dimuat (mendukung konversi silang antar mata uang).
  static double convert({
    required double amount,
    required String fromCurrency,
    required String toCurrency,
    required CurrencyRateModel rateData,
  }) {
    if (amount < 0) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Nominal konversi tidak boleh negatif.',
      );
    }

    final from = fromCurrency.trim().toUpperCase();
    final to = toCurrency.trim().toUpperCase();
    final base = rateData.baseCode.trim().toUpperCase();

    if (from == to) {
      return amount;
    }

    final fromRate = from == base ? 1.0 : rateData.rates[from];
    final toRate = to == base ? 1.0 : rateData.rates[to];

    if (fromRate == null || fromRate <= 0) {
      throw CurrencyServiceException(
        'Mata uang asal ($from) tidak ditemukan dalam data kurs.',
      );
    }
    if (toRate == null || toRate <= 0) {
      throw CurrencyServiceException(
        'Mata uang tujuan ($to) tidak ditemukan dalam data kurs.',
      );
    }

    return amount * (toRate / fromRate);
  }
}
