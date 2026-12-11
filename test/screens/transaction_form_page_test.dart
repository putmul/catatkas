import 'dart:convert';

import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/providers/finance_provider.dart';
import 'package:catat_kas/providers/theme_provider.dart';
import 'package:catat_kas/screens/transaction_form_page.dart';
import 'package:catat_kas/services/currency_service.dart';
import 'package:catat_kas/services/prefs_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_services.dart';

class _FormLauncher extends StatelessWidget {
  const _FormLauncher();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const TransactionFormPage(),
              ),
            );
          },
          child: const Text('Buka Form'),
        ),
      ),
    );
  }
}

void main() {
  late FakeLocalDbService local;
  late FakeFirestoreService remote;
  late FinanceProvider provider;

  setUp(() {
    local = FakeLocalDbService();
    remote = FakeFirestoreService();
    provider = FinanceProvider(
      uid: 'test-uid',
      localDb: local,
      firestore: remote,
      initialMonth: DateTime(2026, 12),
    );
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    ThemeProvider? themeProvider,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<FinanceProvider>.value(value: provider),
          if (themeProvider != null)
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ],
        child: const MaterialApp(home: _FormLauncher()),
      ),
    );
    await tester.tap(find.text('Buka Form'));
    await tester.pumpAndSettle();
  }

  testWidgets('menolak form kosong dengan pesan validasi', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const ValueKey('transaction-save')));
    await tester.pumpAndSettle();

    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Nominal wajib diisi'), findsOneWidget);
    expect(find.text('Kategori wajib dipilih'), findsOneWidget);
  });

  testWidgets('menu kategori muncul di bawah field dengan lebar yang sama', (
    tester,
  ) async {
    await pumpApp(tester);

    final field = find.byKey(const ValueKey('transaction-category'));
    final fieldRect = tester.getRect(field);

    await tester.tap(field);
    await tester.pumpAndSettle();

    final menuItem = find
        .ancestor(
          of: find.text('Makan').last,
          matching: find.byType(PopupMenuItem<String>),
        )
        .first;
    final menuRect = tester.getRect(menuItem);

    expect(menuRect.top, greaterThanOrEqualTo(fieldRect.bottom));
    expect(menuRect.width, closeTo(fieldRect.width, 0.5));

    await tester.tap(find.text('Makan').last);
    await tester.pumpAndSettle();
  });

  testWidgets('menyimpan transaksi dan menutup halaman', (tester) async {
    await pumpApp(tester);

    await tester.enterText(
      find.byKey(const ValueKey('transaction-title')),
      'Makan Siang',
    );
    await tester.enterText(
      find.byKey(const ValueKey('transaction-amount')),
      '15000',
    );
    await tester.tap(find.byKey(const ValueKey('transaction-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaction-save')));
    await tester.pumpAndSettle();

    expect(local.transactionStore, hasLength(1));
    expect(remote.transactionStore, hasLength(1));
    expect(find.byType(TransactionFormPage), findsNothing);
  });

  testWidgets('pemasukan dapat disimpan tanpa memilih kategori', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.enterText(
      find.byKey(const ValueKey('transaction-title')),
      'Beasiswa',
    );
    await tester.enterText(
      find.byKey(const ValueKey('transaction-amount')),
      '500000',
    );
    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('transaction-category')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('transaction-save')));
    await tester.pumpAndSettle();

    expect(local.transactionStore, hasLength(1));
    expect(local.transactionStore.values.single.category, isEmpty);
    expect(
      local.transactionStore.values.single.type,
      TransactionModel.typeIncome,
    );
  });

  testWidgets('nominal USD dikonversi kembali ke IDR saat disimpan', (
    tester,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider(
      PrefsService(),
      currencyService: CurrencyService(
        client: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'result': 'success',
              'base_code': 'IDR',
              'time_last_update_utc': '2026-12-10',
              'rates': {'IDR': 1, 'USD': 0.000054},
            }),
            200,
          );
        }),
      ),
    );
    await themeProvider.loadPreferences();
    await themeProvider.refreshRates();
    await themeProvider.setDefaultCurrency('USD');

    await pumpApp(tester, themeProvider: themeProvider);
    await tester.enterText(
      find.byKey(const ValueKey('transaction-title')),
      'Lunch',
    );
    await tester.enterText(
      find.byKey(const ValueKey('transaction-amount')),
      '5.40',
    );
    await tester.tap(find.byKey(const ValueKey('transaction-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('transaction-save')));
    await tester.pumpAndSettle();

    expect(local.transactionStore.values.single.amount, closeTo(100000, 0.01));
  });
}
