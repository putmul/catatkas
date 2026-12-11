import 'package:catat_kas/config/app_theme.dart';
import 'package:catat_kas/widgets/summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SummaryCard', () {
    testWidgets(
      'menampilkan saldo utama, pemasukan, pengeluaran, dan periode',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: SummaryCard(
                  balance: 1250000,
                  totalIncome: 2000000,
                  totalExpense: 750000,
                  periodLabel: 'Desember 2026',
                ),
              ),
            ),
          ),
        );

        expect(find.text('Saldo Utama'), findsOneWidget);
        expect(find.text('Desember 2026'), findsOneWidget);
        expect(find.text('Rp 1.250.000'), findsOneWidget);
        expect(find.text('Pemasukan'), findsOneWidget);
        expect(find.text('Rp 2.000.000'), findsOneWidget);
        expect(find.text('Pengeluaran'), findsOneWidget);
        expect(find.text('Rp 750.000'), findsOneWidget);
        expect(find.byType(Stack), findsWidgets);
        expect(find.byType(Expanded), findsWidgets);
      },
    );

    testWidgets('menampilkan saldo negatif dan mata uang selain IDR', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SummaryCard(
              balance: -150.5,
              totalIncome: 100,
              totalExpense: 250.5,
              currencyCode: 'USD',
            ),
          ),
        ),
      );

      expect(find.text(r'-$ 150,50'), findsOneWidget);
      expect(find.text(r'$ 100,00'), findsOneWidget);
      expect(find.text(r'$ 250,50'), findsOneWidget);
    });

    testWidgets('mengonversi nominal IDR dengan kurs sebelum memformat', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SummaryCard(
              balance: 100000,
              totalIncome: 100000,
              totalExpense: 0,
              currencyCode: 'USD',
              exchangeRate: 0.000054,
            ),
          ),
        ),
      );

      expect(find.text(r'$ 5,40'), findsNWidgets(2));
    });

    testWidgets('memanggil onTap saat kartu ditekan', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SummaryCard(
              balance: 500000,
              totalIncome: 500000,
              totalExpense: 0,
              onTap: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(SummaryCard));
      expect(tapped, isTrue);
    });

    testWidgets(
      'tidak overflow pada layar sempit dengan nominal sangat besar',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(300, 640)),
              child: Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(16),
                  child: SummaryCard(
                    balance: 999999999999,
                    totalIncome: 999999999999,
                    totalExpense: 888888888888,
                    periodLabel: 'Desember 2026 Periode Panjang',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      },
    );
  });
}
