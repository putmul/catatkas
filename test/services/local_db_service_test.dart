import 'package:catat_kas/models/budget_model.dart';
import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/services/local_db_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late LocalDbService service;

  setUp(() {
    service = LocalDbService(
      factory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await service.close();
  });

  TransactionModel transaction({
    String id = 'tx-1',
    DateTime? date,
    String type = TransactionModel.typeExpense,
    String category = 'Makan',
    double amount = 15000,
  }) {
    return TransactionModel(
      id: id,
      title: 'Makan Siang',
      amount: amount,
      type: type,
      category: category,
      date: date ?? DateTime(2026, 12, 4, 12),
      note: 'warteg',
    );
  }

  group('transactions', () {
    test('simpan lalu baca kembali', () async {
      final tx = transaction();

      await service.upsertTransaction(tx);
      final result = await service.getTransactions(month: 12, year: 2026);

      expect(result, hasLength(1));
      expect(result.first.id, tx.id);
      expect(result.first.amount, 15000.0);
      expect(result.first.date, tx.date);
      expect(result.first.note, 'warteg');
    });

    test('upsert dengan id sama menimpa data lama', () async {
      await service.upsertTransaction(transaction(amount: 15000));
      await service.upsertTransaction(transaction(amount: 20000));

      final result = await service.getTransactions(month: 12, year: 2026);

      expect(result, hasLength(1));
      expect(result.first.amount, 20000.0);
    });

    test('filter bulan hanya mengambil data bulan itu', () async {
      await service.upsertTransaction(
        transaction(id: 'nov', date: DateTime(2026, 11, 30)),
      );
      await service.upsertTransaction(
        transaction(id: 'dec', date: DateTime(2026, 12, 1)),
      );
      await service.upsertTransaction(
        transaction(id: 'jan', date: DateTime(2027, 1, 1)),
      );

      final december = await service.getTransactions(month: 12, year: 2026);

      expect(december.map((tx) => tx.id), ['dec']);
    });

    test('hapus transaksi berdasarkan id', () async {
      await service.upsertTransaction(transaction(id: 'tx-a'));
      await service.upsertTransaction(transaction(id: 'tx-b'));

      await service.deleteTransaction('tx-a');
      final result = await service.getTransactions(month: 12, year: 2026);

      expect(result.map((tx) => tx.id), ['tx-b']);
    });
  });

  group('budgets', () {
    BudgetModel budget({
      int month = 12,
      int year = 2026,
      double limit = 600000,
    }) {
      return BudgetModel(
        id: BudgetModel.buildId('Makan', month, year),
        category: 'Makan',
        limitAmount: limit,
        month: month,
        year: year,
      );
    }

    test('simpan lalu baca kembali dengan limit_amount', () async {
      await service.upsertBudget(budget());

      final result = await service.getBudgets(month: 12, year: 2026);

      expect(result, hasLength(1));
      expect(result.first.category, 'Makan');
      expect(result.first.limitAmount, 600000.0);
    });

    test('filter bulan hanya mengambil anggaran bulan itu', () async {
      await service.upsertBudget(budget(month: 11));
      await service.upsertBudget(budget(month: 12));

      final result = await service.getBudgets(month: 12, year: 2026);

      expect(result.map((b) => b.month), [12]);
    });

    test('hapus anggaran berdasarkan id', () async {
      final item = budget();
      await service.upsertBudget(item);

      await service.deleteBudget(item.id);
      final result = await service.getBudgets(month: 12, year: 2026);

      expect(result, isEmpty);
    });
  });

  test('clearAllData mengosongkan transaksi dan anggaran', () async {
    await service.upsertTransaction(transaction());
    await service.upsertBudget(
      BudgetModel(
        id: BudgetModel.buildId('Makan', 12, 2026),
        category: 'Makan',
        limitAmount: 600000,
        month: 12,
        year: 2026,
      ),
    );

    await service.clearAllData();

    expect(await service.getTransactions(month: 12, year: 2026), isEmpty);
    expect(await service.getBudgets(month: 12, year: 2026), isEmpty);
  });
}
