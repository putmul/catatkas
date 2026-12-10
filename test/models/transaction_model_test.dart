import 'package:catat_kas/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final date = DateTime(2026, 12, 4, 1, 6);

  group('TransactionModel', () {
    test('toMap menyimpan tanggal sebagai ISO-8601', () {
      final model = TransactionModel(
        id: 'tx-1',
        title: 'Makan Siang Warteg',
        amount: 15000,
        type: TransactionModel.typeExpense,
        category: 'Makan',
        date: date,
        note: 'nasi + telur',
      );

      final map = model.toMap();

      expect(map['id'], 'tx-1');
      expect(map['amount'], 15000.0);
      expect(map['type'], 'expense');
      expect(map['date'], '2026-12-04T01:06:00.000');
    });

    test('fromMap membaca nominal int sebagai double', () {
      final model = TransactionModel.fromMap({
        'id': 'tx-2',
        'title': 'Uang Saku',
        'amount': 500000,
        'type': TransactionModel.typeIncome,
        'category': 'Uang Saku',
        'date': '2026-12-01T00:00:00.000',
        'note': null,
      });

      expect(model.amount, 500000.0);
      expect(model.note, isNull);
      expect(model.date, DateTime(2026, 12, 1));
    });

    test('round-trip map dan json konsisten', () {
      final model = TransactionModel(
        id: 'tx-3',
        title: 'Kos',
        amount: 750000,
        type: TransactionModel.typeExpense,
        category: 'Kos',
        date: date,
        note: null,
      );

      final fromMap = TransactionModel.fromMap(model.toMap());
      final fromJson = TransactionModel.fromJson(model.toJson());

      expect(fromMap.id, model.id);
      expect(fromMap.date, model.date);
      expect(fromMap.amount, model.amount);
      expect(fromJson.note, isNull);
      expect(fromJson.toMap(), model.toMap());
    });
  });
}
