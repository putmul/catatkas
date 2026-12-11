import 'package:catat_kas/config/app_routes.dart';
import 'package:catat_kas/config/app_theme.dart';
import 'package:catat_kas/models/budget_model.dart';
import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/providers/finance_provider.dart';
import 'package:catat_kas/screens/home_page.dart';
import 'package:catat_kas/widgets/summary_card.dart';
import 'package:catat_kas/widgets/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/fake_services.dart';

FinanceProvider _createProvider({
  List<TransactionModel> transactions = const [],
  List<BudgetModel> budgets = const [],
  DateTime? initialMonth,
}) {
  final local = FakeLocalDbService();
  final remote = FakeFirestoreService();
  for (final tx in transactions) {
    local.transactionStore[tx.id] = tx;
    remote.transactionStore[tx.id] = tx;
  }
  for (final budget in budgets) {
    local.budgetStore[budget.id] = budget;
    remote.budgetStore[budget.id] = budget;
  }
  return FinanceProvider(
    uid: 'test-uid',
    localDb: local,
    firestore: remote,
    initialMonth: initialMonth ?? DateTime(2026, 12),
  );
}

void main() {
  group('HomePage', () {
    testWidgets(
      'menampilkan ringkasan saldo, peringatan anggaran, dan transaksi',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final provider = _createProvider(
          transactions: [
            TransactionModel(
              id: 'tx-1',
              title: 'Uang Saku Bulanan',
              amount: 2000000,
              type: TransactionModel.typeIncome,
              category: 'Uang Saku',
              date: DateTime(2026, 12, 1),
            ),
            TransactionModel(
              id: 'tx-2',
              title: 'Makan Siang Warteg',
              amount: 500000,
              type: TransactionModel.typeExpense,
              category: 'Makan',
              date: DateTime(2026, 12, 10),
            ),
          ],
          budgets: [
            BudgetModel(
              id: BudgetModel.buildId('Makan', 12, 2026),
              category: 'Makan',
              limitAmount: 550000,
              month: 12,
              year: 2026,
            ),
          ],
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<FinanceProvider>.value(
            value: provider,
            child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SummaryCard), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.byTooltip('Kurs mata uang'), findsNothing);
        expect(find.byTooltip('Sinkronisasi data'), findsOneWidget);
        expect(find.byType(TransactionTile), findsNWidgets(2));
        expect(find.text('Rp 1.500.000'), findsOneWidget);
        expect(find.text('Uang Saku Bulanan'), findsOneWidget);
        expect(find.text('Makan Siang Warteg'), findsOneWidget);
        expect(
          find.textContaining('1 kategori anggaran telah melebihi 80%'),
          findsOneWidget,
        );
      },
    );

    testWidgets('filter chip menyaring transaksi pemasukan dan pengeluaran', (
      tester,
    ) async {
      final provider = _createProvider(
        transactions: [
          TransactionModel(
            id: 'tx-1',
            title: 'Beasiswa',
            amount: 1000000,
            type: TransactionModel.typeIncome,
            category: 'Uang Saku',
            date: DateTime(2026, 12, 2),
          ),
          TransactionModel(
            id: 'tx-2',
            title: 'Ojek Kampus',
            amount: 15000,
            type: TransactionModel.typeExpense,
            category: 'Transportasi',
            date: DateTime(2026, 12, 3),
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>.value(
          value: provider,
          child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Pemasukan'));
      await tester.pumpAndSettle();
      expect(find.text('Beasiswa'), findsOneWidget);
      expect(find.text('Ojek Kampus'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Pengeluaran'));
      await tester.pumpAndSettle();
      expect(find.text('Beasiswa'), findsNothing);
      expect(find.text('Ojek Kampus'), findsOneWidget);
    });

    testWidgets('navigasi ke form tambah/edit dan menampilkan SnackBar hasil', (
      tester,
    ) async {
      Object? receivedArgument = 'UNSET';
      final tx = TransactionModel(
        id: 'tx-edit',
        title: 'Fotokopi Modul',
        amount: 20000,
        type: TransactionModel.typeExpense,
        category: 'Kuliah',
        date: DateTime(2026, 12, 8),
      );
      final provider = _createProvider(transactions: [tx]);

      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomePage(),
            routes: {
              AppRoutes.transactionForm: (context) {
                receivedArgument = ModalRoute.of(context)?.settings.arguments;
                return Scaffold(
                  body: ElevatedButton(
                    onPressed: () =>
                        Navigator.pop(context, 'Transaksi disimpan'),
                    child: const Text('Selesai'),
                  ),
                );
              },
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mode Tambah lewat aksi Catat (arguments harus null)
      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();
      expect(receivedArgument, isNull);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Transaksi disimpan'), findsOneWidget);

      // Mode Edit lewat tap TransactionTile (arguments harus TransactionModel)
      await tester.tap(find.text('Fotokopi Modul'));
      await tester.pumpAndSettle();
      expect(receivedArgument, isA<TransactionModel>());
      expect((receivedArgument as TransactionModel).id, 'tx-edit');
    });

    testWidgets('Drawer menavigasi ke Anggaran dengan argumen bulan & tahun', (
      tester,
    ) async {
      Object? budgetArgs;
      final provider = _createProvider(initialMonth: DateTime(2026, 12));

      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomePage(),
            routes: {
              AppRoutes.budget: (context) {
                budgetArgs = ModalRoute.of(context)?.settings.arguments;
                return const Scaffold(body: Text('Halaman Anggaran'));
              },
              AppRoutes.currency: (_) =>
                  const Scaffold(body: Text('Halaman Kurs')),
              AppRoutes.settings: (_) =>
                  const Scaffold(body: Text('Halaman Pengaturan')),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffoldState = tester.firstState<ScaffoldState>(
        find.byType(Scaffold),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Kurs Mata Uang'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Anggaran'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman Anggaran'), findsOneWidget);
      expect(budgetArgs, {'month': 12, 'year': 2026});
    });

    testWidgets('menghapus transaksi melalui dialog konfirmasi', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final provider = _createProvider(
        transactions: [
          TransactionModel(
            id: 'tx-del',
            title: 'Kopi Susu',
            amount: 18000,
            type: TransactionModel.typeExpense,
            category: 'Makan',
            date: DateTime(2026, 12, 9),
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>.value(
          value: provider,
          child: MaterialApp(theme: AppTheme.light, home: const HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kopi Susu'), findsOneWidget);

      await tester.tap(find.byTooltip('Hapus transaksi'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus transaksi?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Kopi Susu'), findsNothing);
      expect(find.text('Transaksi dihapus'), findsOneWidget);
    });

    testWidgets('tidak overflow pada layar sempit di mode gelap', (
      tester,
    ) async {
      final provider = _createProvider(
        transactions: [
          TransactionModel(
            id: 'tx-long',
            title: 'Pembelian Peralatan Praktikum Laboratorium Komputer',
            amount: 250000,
            type: TransactionModel.typeExpense,
            category: 'Kuliah',
            date: DateTime(2026, 12, 10),
          ),
        ],
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const MediaQuery(
              data: MediaQueryData(size: Size(320, 640)),
              child: HomePage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
