import 'package:catat_kas/config/app_theme.dart';
import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/widgets/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TransactionTile', () {
    testWidgets('menampilkan transaksi pengeluaran dengan warna dan tanda minus',
        (tester) async {
      final tx = TransactionModel(
        id: 'tx-1',
        title: 'Makan Siang Warteg',
        amount: 25000,
        type: TransactionModel.typeExpense,
        category: 'Makan',
        date: DateTime(2026, 12, 10),
        note: 'Nasi + ayam + es teh',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TransactionTile(transaction: tx),
          ),
        ),
      );

      expect(find.text('Makan Siang Warteg'), findsOneWidget);
      expect(find.text('-Rp 25.000'), findsOneWidget);
      expect(find.text('Makan'), findsOneWidget);
      expect(find.text('10 Des 2026'), findsOneWidget);
      expect(find.text('Nasi + ayam + es teh'), findsOneWidget);
      expect(find.byIcon(Icons.restaurant_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_upward_rounded), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);

      final amountWidget = tester.widget<Text>(find.text('-Rp 25.000'));
      expect(amountWidget.style?.color, AppColors.expense);
    });

    testWidgets('menampilkan transaksi pemasukan dengan warna hijau dan tanda plus',
        (tester) async {
      final tx = TransactionModel(
        id: 'tx-2',
        title: 'Kiriman Bulanan',
        amount: 1500000,
        type: TransactionModel.typeIncome,
        category: 'Uang Saku',
        date: DateTime(2026, 12, 1),
        note: '   ',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TransactionTile(transaction: tx),
          ),
        ),
      );

      expect(find.text('Kiriman Bulanan'), findsOneWidget);
      expect(find.text('+Rp 1.500.000'), findsOneWidget);
      expect(find.text('Uang Saku'), findsOneWidget);
      expect(find.text('01 Des 2026'), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_wallet_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_downward_rounded), findsOneWidget);

      final amountWidget = tester.widget<Text>(find.text('+Rp 1.500.000'));
      expect(amountWidget.style?.color, AppColors.income);
    });

    testWidgets('memanggil onTap dan onDelete sesuai aksi pengguna',
        (tester) async {
      var tapped = false;
      var deleted = false;
      final tx = TransactionModel(
        id: 'tx-3',
        title: 'Bayar Kos',
        amount: 750000,
        type: TransactionModel.typeExpense,
        category: 'Kos',
        date: DateTime(2026, 12, 5),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: TransactionTile(
              transaction: tx,
              onTap: () => tapped = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Bayar Kos'));
      expect(tapped, isTrue);

      await tester.tap(find.byTooltip('Hapus transaksi'));
      expect(deleted, isTrue);
    });

    testWidgets('tidak overflow pada layar sempit dengan teks sangat panjang',
        (tester) async {
      final tx = TransactionModel(
        id: 'tx-4',
        title:
            'Pembelian Buku Referensi Mata Kuliah Pengembangan Aplikasi Mobile Semester Ganjil',
        amount: 999999999999,
        type: TransactionModel.typeExpense,
        category: 'Kuliah',
        date: DateTime(2026, 12, 10),
        note:
            'Catatan panjang sekali yang seharusnya dipotong dengan ellipsis agar tidak menyebabkan overflow',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(300, 640)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: TransactionTile(
                  transaction: tx,
                  onTap: () {},
                  onDelete: () {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
