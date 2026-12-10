class CurrencyRateModel {
  final String baseCode;
  final String lastUpdate;
  final Map<String, double> rates;

  const CurrencyRateModel({
    required this.baseCode,
    required this.lastUpdate,
    required this.rates,
  });

  factory CurrencyRateModel.fromJson(Map<String, dynamic> json) {
    final rawRates = (json['rates'] as Map).cast<String, dynamic>();
    return CurrencyRateModel(
      baseCode: (json['base_code'] ?? json['base']) as String,
      lastUpdate:
          (json['time_last_update_utc'] ?? json['date']) as String,
      rates: rawRates.map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'base_code': baseCode,
      'time_last_update_utc': lastUpdate,
      'rates': rates,
    };
  }

  factory CurrencyRateModel.fromMap(Map<String, dynamic> map) {
    return CurrencyRateModel.fromJson(map);
  }

  Map<String, dynamic> toMap() {
    return toJson();
  }
}
