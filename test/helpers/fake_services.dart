import 'package:catat_kas/models/budget_model.dart';
import 'package:catat_kas/models/transaction_model.dart';
import 'package:catat_kas/services/firestore_service.dart';
import 'package:catat_kas/services/local_db_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite/sqflite.dart';

class FakeLocalDbService implements LocalDbService {
  final Map<String, TransactionModel> transactionStore = {};
  final Map<String, BudgetModel> budgetStore = {};
  final Map<String, Map<String, Object?>> pendingChanges = {};

  @override
  String? get dbPath => null;

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<void> close() async {}

  @override
  Future<void> upsertTransaction(TransactionModel transaction) async {
    transactionStore[transaction.id] = transaction;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    transactionStore.remove(id);
  }

  @override
  Future<List<TransactionModel>> getTransactions({
    required int month,
    required int year,
  }) async {
    final result =
        transactionStore.values
            .where((tx) => tx.date.month == month && tx.date.year == year)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    budgetStore[budget.id] = budget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    budgetStore.remove(id);
  }

  @override
  Future<List<BudgetModel>> getBudgets({
    required int month,
    required int year,
  }) async {
    return budgetStore.values
        .where((budget) => budget.month == month && budget.year == year)
        .toList();
  }

  @override
  Future<void> clearAllData() async {
    transactionStore.clear();
    budgetStore.clear();
    pendingChanges.clear();
  }

  @override
  Future<void> enqueueChange({
    required String entity,
    required String id,
    required String operation,
    String? payload,
  }) async {
    pendingChanges['$entity:$id'] = {
      'id': '$entity:$id',
      'entity': entity,
      'operation': operation,
      'payload': payload,
    };
  }

  @override
  Future<List<Map<String, Object?>>> getPendingChanges() async =>
      pendingChanges.values.toList();

  @override
  Future<void> removePendingChange(String id) async {
    pendingChanges.remove(id);
  }
}

class FakeFirestoreService implements FirestoreService {
  FakeFirestoreService({this.failFetch = false, this.failWrites = false});

  bool failFetch;
  bool failWrites;
  int _counter = 0;
  final Map<String, TransactionModel> transactionStore = {};
  final Map<String, BudgetModel> budgetStore = {};

  @override
  String get uid => 'test-uid';

  @override
  FirebaseFirestore? get firestore => null;

  @override
  String newTransactionId() => 'tx-${_counter++}';

  @override
  Future<void> upsertTransaction(TransactionModel transaction) async {
    if (failWrites) {
      throw Exception('write failed');
    }
    transactionStore[transaction.id] = transaction;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    if (failWrites) {
      throw Exception('write failed');
    }
    transactionStore.remove(id);
  }

  @override
  Future<List<TransactionModel>> fetchTransactions() async {
    if (failFetch) {
      throw Exception('offline');
    }
    return transactionStore.values.toList();
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    if (failWrites) {
      throw Exception('write failed');
    }
    budgetStore[budget.id] = budget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    if (failWrites) {
      throw Exception('write failed');
    }
    budgetStore.remove(id);
  }

  @override
  Future<List<BudgetModel>> fetchBudgets() async {
    if (failFetch) {
      throw Exception('offline');
    }
    return budgetStore.values.toList();
  }
}
