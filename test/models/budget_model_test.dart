import 'package:catat_kas/models/budget_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BudgetModel', () {
    test('buildId memakai format kategori_bulan_tahun', () {
      expect(BudgetModel.buildId('Makan', 12, 2026), 'Makan_12_2026');
    });

    test('toMap memakai kolom limit_amount', () {
      final model = BudgetModel(
        id: BudgetModel.buildId('Makan', 12, 2026),
        category: 'Makan',
        limitAmount: 600000,
        month: 12,
        year: 2026,
      );

      final map = model.toMap();

      expect(map['limit_amount'], 600000.0);
      expect(map.containsKey('limitAmount'), isFalse);
      expect(map['month'], 12);
      expect(map['year'], 2026);
    });

    test('fromMap membaca limit_amount dan round-trip konsisten', () {
      final model = BudgetModel.fromMap({
        'id': 'Transportasi_12_2026',
        'category': 'Transportasi',
        'limit_amount': 200000,
        'month': 12,
        'year': 2026,
      });

      expect(model.limitAmount, 200000.0);
      expect(model.toJson(), {
        'id': 'Transportasi_12_2026',
        'category': 'Transportasi',
        'limit_amount': 200000.0,
        'month': 12,
        'year': 2026,
      });
    });
  });
}
