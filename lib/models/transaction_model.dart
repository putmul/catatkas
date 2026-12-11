class TransactionModel {
  static const typeIncome = 'income';
  static const typeExpense = 'expense';

  static const categories = [
    'Makan',
    'Kos',
    'Transportasi',
    'Uang Saku',
    'Kuliah',
    'Hiburan',
    'Lainnya',
  ];

  final String id;
  final String title;
  final double amount;
  final String type;
  final String category;
  final DateTime date;
  final String? note;

  const TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.note,
  });

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] as String,
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      note: map['note'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'type': type,
      'category': category,
      'date': date.toIso8601String(),
      'note': note,
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel.fromMap(json);
  }

  Map<String, dynamic> toJson() {
    return toMap();
  }
}
