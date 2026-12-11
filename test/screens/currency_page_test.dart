import 'dart:async';
import 'dart:convert';

import 'package:catat_kas/config/app_theme.dart';
import 'package:catat_kas/screens/currency_page.dart';
import 'package:catat_kas/services/currency_service.dart';
import 'package:catat_kas/widgets/skeleton_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _sampleApiResponse() {
  return jsonEncode({
    'result': 'success',
    'base_code': 'IDR',
    'time_last_update_utc': 'Thu, 10 Dec 2026 00:00:01 +0000',
    'rates': {
      'IDR': 1,
      'USD': 0.0000625, // 1 USD = 16.000 IDR
      'EUR': 0.00005, // 1 EUR = 20.000 IDR
      'JPY': 0.01, // 1 JPY = 100 IDR
    },
  });
}

void main() {
  group('CurrencyPage', () {
    testWidgets('menampilkan state loading saat mengambil data kurs', (
      tester,
    ) async {
      final completer = Completer<http.Response>();
      final service = CurrencyService(
        client: MockClient((_) => completer.future),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CurrencyPage(currencyService: service),
        ),
      );

      expect(find.byType(CurrencySkeleton), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);

      completer.complete(http.Response(_sampleApiResponse(), 200));
      await tester.pumpAndSettle();
      expect(find.text('Kalkulator Konversi'), findsOneWidget);
    });

    testWidgets(
      'menampilkan error dan berhasil memuat ulang saat tombol retry ditekan',
      (tester) async {
        var attempt = 0;
        final service = CurrencyService(
          client: MockClient((_) async {
            attempt++;
            if (attempt == 1) {
              return http.Response('Service Unavailable', 503);
            }
            return http.Response(_sampleApiResponse(), 200);
          }),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: CurrencyPage(currencyService: service),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gagal Memuat Kurs'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kalkulator Konversi'), findsOneWidget);
        expect(find.textContaining('10 Des 2026'), findsOneWidget);
      },
    );

    testWidgets(
      'kalkulator menghitung konversi, swap mata uang, dan pilih kurs populer',
      (tester) async {
        final service = CurrencyService(
          client: MockClient(
            (_) async => http.Response(_sampleApiResponse(), 200),
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: CurrencyPage(currencyService: service),
          ),
        );
        await tester.pumpAndSettle();

        // Default 100.000 IDR -> 6,25 USD
        expect(find.text(r'$ 6,25'), findsOneWidget);

        // Ubah nominal menjadi 160000 -> 10,00 USD
        await tester.enterText(find.byType(TextField), '160000');
        await tester.pump();
        expect(find.text(r'$ 10,00'), findsOneWidget);

        // Tekan tombol tukar mata uang -> 160000 USD -> 2.560.000.000 IDR
        await tester.tap(find.byTooltip('Tukar mata uang'));
        await tester.pump();
        expect(find.text('Rp 2.560.000.000'), findsOneWidget);

        // Pilih EUR dari daftar kurs populer -> 160.000 IDR = 8,00 EUR
        await tester.scrollUntilVisible(
          find.text('Euro'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Euro'));
        await tester.pump();
        expect(find.text('€ 8,00'), findsOneWidget);
      },
    );

    testWidgets('tidak overflow pada layar sempit di mode gelap', (
      tester,
    ) async {
      final service = CurrencyService(
        client: MockClient(
          (_) async => http.Response(_sampleApiResponse(), 200),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 640)),
            child: CurrencyPage(currencyService: service),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
