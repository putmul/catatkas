import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';

class FirestoreService {
  FirestoreService({required this.uid, this.firestore});

  final String uid;
  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _transactions =>
      _db.collection('users').doc(uid).collection('transactions');

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _db.collection('users').doc(uid).collection('budgets');

  String newTransactionId() => _transactions.doc().id;

  Future<void> upsertTransaction(TransactionModel transaction) async {
    await _transactions.doc(transaction.id).set(transaction.toMap());
  }

  Future<void> deleteTransaction(String id) async {
    await _transactions.doc(id).delete();
  }

  Future<List<TransactionModel>> fetchTransactions() async {
    final snapshot =
        await _transactions.orderBy('date', descending: true).get();
    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data()))
        .toList();
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    await _budgets.doc(budget.id).set(budget.toMap());
  }

  Future<void> deleteBudget(String id) async {
    await _budgets.doc(id).delete();
  }

  Future<List<BudgetModel>> fetchBudgets() async {
    final snapshot = await _budgets.orderBy('category').get();
    return snapshot.docs.map((doc) => BudgetModel.fromMap(doc.data())).toList();
  }
}
