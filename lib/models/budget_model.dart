class BudgetModel {
  final String id;
  final String category;
  final double limitAmount;
  final int month;
  final int year;

  const BudgetModel({
    required this.id,
    required this.category,
    required this.limitAmount,
    required this.month,
    required this.year,
  });

  static String buildId(String category, int month, int year) {
    return '${category}_${month}_$year';
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as String,
      category: map['category'] as String,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      month: (map['month'] as num).toInt(),
      year: (map['year'] as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'limit_amount': limitAmount,
      'month': month,
      'year': year,
    };
  }

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel.fromMap(json);
  }

  Map<String, dynamic> toJson() {
    return toMap();
  }
}
