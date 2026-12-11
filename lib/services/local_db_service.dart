import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/budget_model.dart';
import '../models/transaction_model.dart';

class LocalDbService {
  LocalDbService({DatabaseFactory? factory, this.dbPath})
    : _factory = factory ?? databaseFactory;

  static final LocalDbService instance = LocalDbService();

  static const dbName = 'catatkas.db';
  static const dbVersion = 2;
  static const transactionsTable = 'transactions';
  static const budgetsTable = 'budgets';
  static const pendingChangesTable = 'pending_changes';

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
        onUpgrade: _onUpgrade,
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
    await _createPendingChangesTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPendingChangesTable(db);
    }
  }

  Future<void> _createPendingChangesTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE $pendingChangesTable (
        id TEXT PRIMARY KEY,
        entity TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload TEXT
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
    await db.delete(transactionsTable, where: 'id = ?', whereArgs: [id]);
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
    await db.delete(budgetsTable, where: 'id = ?', whereArgs: [id]);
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
      await txn.delete(pendingChangesTable);
    });
  }

  Future<void> enqueueChange({
    required String entity,
    required String id,
    required String operation,
    String? payload,
  }) async {
    final db = await database;
    await db.insert(pendingChangesTable, {
      'id': '$entity:$id',
      'entity': entity,
      'operation': operation,
      'payload': payload,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, Object?>>> getPendingChanges() async {
    final db = await database;
    return db.query(pendingChangesTable, orderBy: 'rowid ASC');
  }

  Future<void> removePendingChange(String id) async {
    final db = await database;
    await db.delete(pendingChangesTable, where: 'id = ?', whereArgs: [id]);
  }

  String _monthPrefix(int month, int year) {
    final paddedMonth = month.toString().padLeft(2, '0');
    return '$year-$paddedMonth-%';
  }
}
