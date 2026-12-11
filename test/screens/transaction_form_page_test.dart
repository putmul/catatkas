import 'package:catat_kas/providers/finance_provider.dart';
import 'package:catat_kas/screens/transaction_form_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<FinanceProvider>.value(
        value: provider,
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
}
