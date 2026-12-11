import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider({
    required this.uid,
    LocalDbService? localDb,
    FirestoreService? firestore,
    DateTime? initialMonth,
  }) : _localDb = localDb ?? LocalDbService.instance,
       _firestore = firestore ?? FirestoreService(uid: uid),
       selectedMonth =
           initialMonth ?? DateTime(DateTime.now().year, DateTime.now().month);

  final String uid;
  final LocalDbService _localDb;
  final FirestoreService _firestore;

  bool isLoading = false;
  String? errorMessage;
  DateTime selectedMonth;
  List<TransactionModel> transactions = [];
  List<BudgetModel> budgets = [];

  int get selectedMonthNumber => selectedMonth.month;
  int get selectedYear => selectedMonth.year;

  double get totalIncome => _totalForType(TransactionModel.typeIncome);
  double get totalExpense => _totalForType(TransactionModel.typeExpense);
  double get balance => totalIncome - totalExpense;

  double _totalForType(String type) => transactions
      .where((tx) => tx.type == type)
      .fold(0.0, (total, tx) => total + tx.amount);

  double spentForCategory(String category) => transactions
      .where(
        (tx) =>
            tx.type == TransactionModel.typeExpense && tx.category == category,
      )
      .fold(0.0, (total, tx) => total + tx.amount);

  BudgetModel? budgetForCategory(String category) {
    for (final budget in budgets) {
      if (budget.category == category) {
        return budget;
      }
    }
    return null;
  }

  Future<void> loadData() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      await _loadCache();
    } catch (_) {
      errorMessage = 'Gagal memuat data lokal.';
    }
    isLoading = false;
    notifyListeners();
    await refreshFromRemote();
  }

  Future<void> refreshFromRemote() async {
    try {
      await _syncPendingChanges();
      final remoteTransactions = await _firestore.fetchTransactions();
      for (final transaction in remoteTransactions) {
        await _localDb.upsertTransaction(transaction);
      }
      final remoteBudgets = await _firestore.fetchBudgets();
      for (final budget in remoteBudgets) {
        await _localDb.upsertBudget(budget);
      }
      errorMessage = null;
      await _loadCache();
    } catch (_) {
      errorMessage = 'Gagal sinkronisasi data cloud. Menampilkan data lokal.';
    }
    notifyListeners();
  }

  Future<void> setMonth(int month, int year) async {
    selectedMonth = DateTime(year, month);
    try {
      await _loadCache();
      errorMessage = null;
    } catch (_) {
      errorMessage = 'Gagal memuat data lokal.';
    }
    notifyListeners();
  }

  Future<String?> addTransaction({
    required String title,
    required double amount,
    required String type,
    required String category,
    required DateTime date,
    String? note,
  }) {
    final transaction = TransactionModel(
      id: _firestore.newTransactionId(),
      title: title,
      amount: amount,
      type: type,
      category: category,
      date: date,
      note: note,
    );
    return _saveTransaction(transaction, 'Transaksi disimpan');
  }

  Future<String?> updateTransaction(TransactionModel transaction) {
    return _saveTransaction(transaction, 'Transaksi diperbarui');
  }

  Future<String?> deleteTransaction(String id) async {
    try {
      await _localDb.deleteTransaction(id);
    } catch (_) {
      errorMessage = 'Gagal menghapus data lokal.';
      notifyListeners();
      return null;
    }
    try {
      await _firestore.deleteTransaction(id);
      errorMessage = null;
    } catch (_) {
      await _localDb.enqueueChange(
        entity: 'transaction',
        id: id,
        operation: 'delete',
      );
      errorMessage = 'Terhapus lokal, gagal sinkron ke cloud.';
    }
    await _reload();
    return 'Transaksi dihapus';
  }

  Future<String?> saveBudget({
    required String category,
    required double limit,
    required int month,
    required int year,
  }) async {
    final budget = BudgetModel(
      id: BudgetModel.buildId(category, month, year),
      category: category,
      limitAmount: limit,
      month: month,
      year: year,
    );
    try {
      await _localDb.upsertBudget(budget);
    } catch (_) {
      errorMessage = 'Gagal menyimpan anggaran lokal.';
      notifyListeners();
      return null;
    }
    try {
      await _firestore.upsertBudget(budget);
      errorMessage = null;
    } catch (_) {
      await _localDb.enqueueChange(
        entity: 'budget',
        id: budget.id,
        operation: 'upsert',
        payload: jsonEncode(budget.toMap()),
      );
      errorMessage = 'Anggaran tersimpan lokal, gagal sinkron ke cloud.';
    }
    await _reload();
    return 'Anggaran disimpan';
  }

  Future<String?> deleteBudget(String id) async {
    try {
      await _localDb.deleteBudget(id);
    } catch (_) {
      errorMessage = 'Gagal menghapus anggaran lokal.';
      notifyListeners();
      return null;
    }
    try {
      await _firestore.deleteBudget(id);
      errorMessage = null;
    } catch (_) {
      await _localDb.enqueueChange(
        entity: 'budget',
        id: id,
        operation: 'delete',
      );
      errorMessage = 'Anggaran terhapus lokal, gagal sinkron ke cloud.';
    }
    await _reload();
    return 'Anggaran dihapus';
  }

  void reset() {
    transactions = [];
    budgets = [];
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  Future<String?> _saveTransaction(
    TransactionModel transaction,
    String message,
  ) async {
    try {
      await _localDb.upsertTransaction(transaction);
    } catch (_) {
      errorMessage = 'Gagal menyimpan data lokal.';
      notifyListeners();
      return null;
    }
    try {
      await _firestore.upsertTransaction(transaction);
      errorMessage = null;
    } catch (_) {
      await _localDb.enqueueChange(
        entity: 'transaction',
        id: transaction.id,
        operation: 'upsert',
        payload: jsonEncode(transaction.toMap()),
      );
      errorMessage = 'Data tersimpan lokal, gagal sinkron ke cloud.';
    }
    await _reload();
    return message;
  }

  Future<void> _reload() async {
    try {
      await _loadCache();
    } catch (_) {
      errorMessage = 'Gagal memuat data lokal.';
    }
    notifyListeners();
  }

  Future<void> _loadCache() async {
    transactions = await _localDb.getTransactions(
      month: selectedMonth.month,
      year: selectedMonth.year,
    );
    budgets = await _localDb.getBudgets(
      month: selectedMonth.month,
      year: selectedMonth.year,
    );
  }

  Future<void> _syncPendingChanges() async {
    final pending = await _localDb.getPendingChanges();
    for (final change in pending) {
      final entity = change['entity'] as String;
      final operation = change['operation'] as String;
      final id = change['id'] as String;
      if (entity == 'transaction') {
        if (operation == 'delete') {
          await _firestore.deleteTransaction(
            id.substring('transaction:'.length),
          );
        } else {
          final payload =
              jsonDecode(change['payload'] as String) as Map<String, dynamic>;
          await _firestore.upsertTransaction(TransactionModel.fromMap(payload));
        }
      } else if (entity == 'budget') {
        if (operation == 'delete') {
          await _firestore.deleteBudget(id.substring('budget:'.length));
        } else {
          final payload =
              jsonDecode(change['payload'] as String) as Map<String, dynamic>;
          await _firestore.upsertBudget(BudgetModel.fromMap(payload));
        }
      }
      await _localDb.removePendingChange(id);
    }
  }
}
