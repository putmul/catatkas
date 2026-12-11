import 'package:catat_kas/models/budget_model.dart';
import 'package:catat_kas/providers/finance_provider.dart';
import 'package:catat_kas/screens/budget_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_services.dart';

void main() {
  testWidgets('menampilkan daftar kategori anggaran', (tester) async {
    final local = FakeLocalDbService();
    final remote = FakeFirestoreService();
    local.budgetStore['Makan_12_2026'] = BudgetModel(
      id: BudgetModel.buildId('Makan', 12, 2026),
      category: 'Makan',
      limitAmount: 600000,
      month: 12,
      year: 2026,
    );
    final provider = FinanceProvider(
      uid: 'test-uid',
      localDb: local,
      firestore: remote,
      initialMonth: DateTime(2026, 12),
    );
    await provider.loadData();

    await tester.pumpWidget(
      ChangeNotifierProvider<FinanceProvider>.value(
        value: provider,
        child: const MaterialApp(home: BudgetPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anggaran'), findsOneWidget);
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Makan'), findsOneWidget);
    expect(find.text('Rp 0 / Rp 600.000'), findsOneWidget);
    expect(find.text('Belum diatur'), findsWidgets);
  });
}
