import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';

class LocalDbService {
  LocalDbService({DatabaseFactory? factory, this.dbPath})
      : _factory = factory ?? databaseFactory;

  static final LocalDbService instance = LocalDbService();

  static const dbName = 'catatkas.db';
  static const dbVersion = 1;
  static const transactionsTable = 'transactions';
  static const budgetsTable = 'budgets';

  final DatabaseFactory _factory;
  final String? dbPath;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final resolvedPath =
        dbPath ?? p.join(await _factory.getDatabasesPath(), dbName);
    final db = await _factory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onCreate: _onCreate,
      ),
    );
    _database = db;
    return db;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $transactionsTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE $budgetsTable (
        id TEXT PRIMARY KEY,
        category TEXT NOT NULL,
        limit_amount REAL NOT NULL,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL
      )
    ''');
  }

  Future<void> upsertTransaction(TransactionModel transaction) async {
    final db = await database;
    await db.insert(
      transactionsTable,
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete(
      transactionsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TransactionModel>> getTransactions({
    required int month,
    required int year,
  }) async {
    final db = await database;
    final rows = await db.query(
      transactionsTable,
      where: 'date LIKE ?',
      whereArgs: [_monthPrefix(month, year)],
      orderBy: 'date DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    final db = await database;
    await db.insert(
      budgetsTable,
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete(
      budgetsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<BudgetModel>> getBudgets({
    required int month,
    required int year,
  }) async {
    final db = await database;
    final rows = await db.query(
      budgetsTable,
      where: 'month = ? AND year = ?',
      whereArgs: [month, year],
      orderBy: 'category ASC',
    );
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(transactionsTable);
      await txn.delete(budgetsTable);
    });
  }

  String _monthPrefix(int month, int year) {
    final paddedMonth = month.toString().padLeft(2, '0');
    return '$year-$paddedMonth-%';
  }
}
