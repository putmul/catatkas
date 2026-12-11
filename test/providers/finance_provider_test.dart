import 'package:catat_kas/models/budget_model.dart';
import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/providers/finance_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_services.dart';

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

  TransactionModel transaction({
    required String id,
    required double amount,
    required String type,
    String category = 'Makan',
    DateTime? date,
  }) {
    return TransactionModel(
      id: id,
      title: id,
      amount: amount,
      type: type,
      category: category,
      date: date ?? DateTime(2026, 12, 5),
      note: null,
    );
  }

  void seedLocal() {
    local.transactionStore['t1'] = transaction(
      id: 't1',
      amount: 150000,
      type: TransactionModel.typeExpense,
    );
    local.transactionStore['t2'] = transaction(
      id: 't2',
      amount: 500000,
      type: TransactionModel.typeIncome,
      category: 'Uang Saku',
      date: DateTime(2026, 12, 1),
    );
    local.budgetStore['Makan_12_2026'] = BudgetModel(
      id: BudgetModel.buildId('Makan', 12, 2026),
      category: 'Makan',
      limitAmount: 200000,
      month: 12,
      year: 2026,
    );
  }

  test('loadData menghitung total dan pemakaian anggaran dari cache', () async {
    seedLocal();

    await provider.loadData();

    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
    expect(provider.totalIncome, 500000);
    expect(provider.totalExpense, 150000);
    expect(provider.balance, 350000);
    expect(provider.spentForCategory('Makan'), 150000);
    expect(provider.budgetForCategory('Makan')?.limitAmount, 200000);
  });

  test('kegagalan cloud tidak menghapus data cache', () async {
    seedLocal();
    remote.failFetch = true;

    await provider.loadData();

    expect(provider.errorMessage, isNotNull);
    expect(provider.transactions, hasLength(2));
    expect(provider.totalExpense, 150000);
  });

  test('refreshFromRemote menyimpan data cloud ke cache lokal', () async {
    await provider.loadData();
    remote.transactionStore['remote-1'] = transaction(
      id: 'remote-1',
      amount: 50000,
      type: TransactionModel.typeExpense,
      category: 'Hiburan',
      date: DateTime(2026, 12, 9),
    );

    await provider.refreshFromRemote();

    expect(provider.transactions.map((tx) => tx.id), contains('remote-1'));
    expect(local.transactionStore.containsKey('remote-1'), isTrue);
  });

  test(
    'addTransaction menyimpan ke SQLite dan Firestore dengan id sama',
    () async {
      await provider.loadData();

      final message = await provider.addTransaction(
        title: 'Makan Siang',
        amount: 25000,
        type: TransactionModel.typeExpense,
        category: 'Makan',
        date: DateTime(2026, 12, 10),
        note: 'warteg',
      );

      expect(message, 'Transaksi disimpan');
      expect(local.transactionStore, hasLength(1));
      expect(remote.transactionStore, hasLength(1));
      expect(
        local.transactionStore.keys.first,
        remote.transactionStore.keys.first,
      );
    },
  );

  test('addTransaction tetap sukses lokal saat cloud gagal', () async {
    await provider.loadData();
    remote.failWrites = true;

    final message = await provider.addTransaction(
      title: 'Makan Siang',
      amount: 25000,
      type: TransactionModel.typeExpense,
      category: 'Makan',
      date: DateTime(2026, 12, 10),
    );

    expect(message, 'Transaksi disimpan');
    expect(local.transactionStore, hasLength(1));
    expect(provider.errorMessage, isNotNull);
    expect(local.pendingChanges, hasLength(1));
  });

  test(
    'refreshFromRemote mengirim ulang perubahan lokal yang tertunda',
    () async {
      await provider.loadData();
      remote.failWrites = true;
      await provider.addTransaction(
        title: 'Makan Siang',
        amount: 25000,
        type: TransactionModel.typeExpense,
        category: 'Makan',
        date: DateTime(2026, 12, 10),
      );
      final id = local.transactionStore.keys.single;
      expect(remote.transactionStore, isEmpty);

      remote.failWrites = false;
      await provider.refreshFromRemote();

      expect(remote.transactionStore[id]?.amount, 25000);
      expect(local.pendingChanges, isEmpty);
    },
  );

  test('updateTransaction menimpa data lama', () async {
    await provider.loadData();
    await provider.addTransaction(
      title: 'Makan',
      amount: 25000,
      type: TransactionModel.typeExpense,
      category: 'Makan',
      date: DateTime(2026, 12, 10),
    );
    final id = local.transactionStore.keys.first;

    final message = await provider.updateTransaction(
      TransactionModel(
        id: id,
        title: 'Makan Malam',
        amount: 30000,
        type: TransactionModel.typeExpense,
        category: 'Makan',
        date: DateTime(2026, 12, 10),
      ),
    );

    expect(message, 'Transaksi diperbarui');
    expect(local.transactionStore, hasLength(1));
    expect(local.transactionStore[id]?.amount, 30000);
    expect(remote.transactionStore[id]?.amount, 30000);
  });

  test('deleteTransaction menghapus dari SQLite dan Firestore', () async {
    seedLocal();

    final message = await provider.deleteTransaction('t1');

    expect(message, 'Transaksi dihapus');
    expect(local.transactionStore.containsKey('t1'), isFalse);
    expect(remote.transactionStore.containsKey('t1'), isFalse);
  });

  test('saveBudget menyimpan dengan id kategori_bulan_tahun', () async {
    await provider.loadData();

    final message = await provider.saveBudget(
      category: 'Makan',
      limit: 600000,
      month: 12,
      year: 2026,
    );

    expect(message, 'Anggaran disimpan');
    expect(local.budgetStore.containsKey('Makan_12_2026'), isTrue);
    expect(remote.budgetStore.containsKey('Makan_12_2026'), isTrue);
    expect(provider.budgetForCategory('Makan')?.limitAmount, 600000);
  });

  test('deleteBudget menghapus anggaran', () async {
    await provider.loadData();
    await provider.saveBudget(
      category: 'Makan',
      limit: 600000,
      month: 12,
      year: 2026,
    );

    final message = await provider.deleteBudget('Makan_12_2026');

    expect(message, 'Anggaran dihapus');
    expect(local.budgetStore, isEmpty);
    expect(remote.budgetStore, isEmpty);
  });

  test('setMonth memuat data bulan lain', () async {
    seedLocal();
    local.transactionStore['nov'] = transaction(
      id: 'nov',
      amount: 75000,
      type: TransactionModel.typeExpense,
      date: DateTime(2026, 11, 20),
    );

    await provider.loadData();
    await provider.setMonth(11, 2026);

    expect(provider.selectedMonth, DateTime(2026, 11));
    expect(provider.transactions.map((tx) => tx.id), ['nov']);
    expect(provider.totalExpense, 75000);
    expect(provider.budgets, isEmpty);
  });

  test('reset mengosongkan state', () async {
    seedLocal();
    await provider.loadData();

    provider.reset();

    expect(provider.transactions, isEmpty);
    expect(provider.budgets, isEmpty);
    expect(provider.errorMessage, isNull);
  });
}
