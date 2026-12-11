import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/currency_rate_model.dart';
import '../services/currency_service.dart';
import '../utils/currency_formatter.dart';

class CurrencyPage extends StatefulWidget {
  const CurrencyPage({
    super.key,
    this.currencyService,
  });

  final CurrencyService? currencyService;

  @override
  State<CurrencyPage> createState() => _CurrencyPageState();
}

class _CurrencyPageState extends State<CurrencyPage> {
  static const List<({String label, String value})> _presetAmounts = [
    (label: '50rb', value: '50000'),
    (label: '100rb', value: '100000'),
    (label: '500rb', value: '500000'),
    (label: '1jt', value: '1000000'),
  ];

  late final CurrencyService _service;
  late Future<CurrencyRateModel> _ratesFuture;
  final TextEditingController _amountController =
      TextEditingController(text: '100000');

  String _fromCurrency = ApiConfig.defaultBaseCurrency;
  String _toCurrency = 'USD';

  @override
  void initState() {
    super.initState();
    _service = widget.currencyService ?? CurrencyService();
    _ratesFuture = _service.fetchLatestRates();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _reloadRates() {
    setState(() {
      _ratesFuture = _service.fetchLatestRates();
    });
  }

  Future<void> _refreshRates() async {
    final future = _service.fetchLatestRates();
    setState(() {
      _ratesFuture = future;
    });
    try {
      await future;
    } catch (_) {
      // Error akan ditampilkan oleh FutureBuilder.
    }
  }

  double get _parsedAmount {
    final normalized =
        _amountController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed < 0) {
      return 0;
    }
    return parsed;
  }

  List<String> _orderedCurrencies(CurrencyRateModel rateData) {
    final available = rateData.rates.keys.toSet();
    available.add(rateData.baseCode.toUpperCase());

    final ordered = <String>[];
    if (available.remove(rateData.baseCode.toUpperCase())) {
      ordered.add(rateData.baseCode.toUpperCase());
    }
    for (final code in ApiConfig.featuredCurrencies) {
      if (available.remove(code)) {
        ordered.add(code);
      }
    }
    final remaining = available.toList()..sort();
    ordered.addAll(remaining);
    return ordered;
  }

  String _resolveCurrency(
    String current,
    List<String> available, {
    String? fallbackExclude,
  }) {
    if (available.contains(current)) {
      return current;
    }
    for (final code in available) {
      if (code != fallbackExclude) {
        return code;
      }
    }
    return available.first;
  }

  void _swapCurrencies(String activeFrom, String activeTo) {
    setState(() {
      _fromCurrency = activeTo;
      _toCurrency = activeFrom;
    });
  }

  void _selectPresetAmount(String value) {
    _amountController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kurs Mata Uang',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            onPressed: _reloadRates,
            tooltip: 'Perbarui kurs',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<CurrencyRateModel>(
          future: _ratesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingView();
            }

            if (snapshot.hasError) {
              return _ErrorView(
                message: snapshot.error.toString(),
                onRetry: _reloadRates,
              );
            }

            final rateData = snapshot.data;
            if (rateData == null) {
              return _ErrorView(
                message: 'Data kurs tidak tersedia.',
                onRetry: _reloadRates,
              );
            }

            return _buildContent(context, rateData);
          },
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, CurrencyRateModel rateData) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor =
        isDark ? theme.colorScheme.onSurface : AppColors.textPrimary;
    final subtitleColor =
        isDark ? theme.colorScheme.onSurfaceVariant : AppColors.textSecondary;

    final currencies = _orderedCurrencies(rateData);
    final activeFrom = _resolveCurrency(_fromCurrency, currencies);
    final activeTo = _resolveCurrency(
      _toCurrency,
      currencies,
      fallbackExclude: activeFrom,
    );

    final amount = _parsedAmount;
    final convertedAmount = CurrencyService.convert(
      amount: amount,
      fromCurrency: activeFrom,
      toCurrency: activeTo,
      rateData: rateData,
    );
    final unitRate = CurrencyService.convert(
      amount: 1,
      fromCurrency: activeFrom,
      toCurrency: activeTo,
      rateData: rateData,
    );

    final featuredList = ApiConfig.featuredCurrencies
        .where(
          (code) =>
              code != rateData.baseCode.toUpperCase() &&
              rateData.rates.containsKey(code),
        )
        .toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refreshRates,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LastUpdatedBanner(
              baseCode: rateData.baseCode,
              lastUpdateLabel:
                  CurrencyFormatter.formatApiLastUpdate(rateData.lastUpdate),
            ),
            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(
                              alpha: isDark ? 0.22 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.calculate_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kalkulator Konversi',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: titleColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Nominal ($activeFrom)',
                        prefixText:
                            CurrencyFormatter.currencySymbol(activeFrom),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _presetAmounts
                            .map(
                              (preset) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  label: Text(preset.label),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      _selectPresetAmount(preset.value),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: _CurrencyDropdown(
                            label: 'Dari',
                            value: activeFrom,
                            currencies: currencies,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _fromCurrency = value);
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: IconButton.filledTonal(
                            onPressed: () =>
                                _swapCurrencies(activeFrom, activeTo),
                            tooltip: 'Tukar mata uang',
                            icon: const Icon(Icons.swap_horiz_rounded),
                          ),
                        ),
                        Expanded(
                          child: _CurrencyDropdown(
                            label: 'Ke',
                            value: activeTo,
                            currencies: currencies,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _toCurrency = value);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? const [Color(0xFF16324F), Color(0xFF0F243A)]
                              : const [AppColors.primary, Color(0xFF1565C0)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${CurrencyFormatter.formatCurrency(amount, currencyCode: activeFrom)} =',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            CurrencyFormatter.formatCurrency(
                              convertedAmount,
                              currencyCode: activeTo,
                            ),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '1 $activeFrom = ${CurrencyFormatter.formatExchangeRate(unitRate)} $activeTo',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kurs Populer (${rateData.baseCode})',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: titleColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Ketuk untuk pilih',
                  style: TextStyle(
                    fontSize: 12,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final code in featuredList)
              _RateListCard(
                baseCode: rateData.baseCode,
                targetCode: code,
                rateFromBase: rateData.rates[code]!,
                isSelected: activeTo == code,
                onTap: () {
                  setState(() {
                    _fromCurrency = rateData.baseCode;
                    _toCurrency = code;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _LastUpdatedBanner extends StatelessWidget {
  const _LastUpdatedBanner({
    required this.baseCode,
    required this.lastUpdateLabel,
  });

  final String baseCode;
  final String lastUpdateLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_outlined,
            size: 18,
            color: AppColors.secondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Basis $baseCode • Pembaruan: $lastUpdateLabel',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.secondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyDropdown extends StatelessWidget {
  const _CurrencyDropdown({
    required this.label,
    required this.value,
    required this.currencies,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> currencies;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: currencies
              .map(
                (code) => DropdownMenuItem<String>(
                  value: code,
                  child: Text(
                    code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _RateListCard extends StatelessWidget {
  const _RateListCard({
    required this.baseCode,
    required this.targetCode,
    required this.rateFromBase,
    required this.isSelected,
    required this.onTap,
  });

  final String baseCode;
  final String targetCode;
  final double rateFromBase;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor =
        isDark ? theme.colorScheme.onSurface : AppColors.textPrimary;
    final subtitleColor =
        isDark ? theme.colorScheme.onSurfaceVariant : AppColors.textSecondary;

    final inverseRate = rateFromBase > 0 ? 1 / rateFromBase : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (isSelected ? AppColors.primary : AppColors.secondary)
                      .withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  targetCode,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color:
                        isSelected ? AppColors.primary : AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.currencyName(targetCode),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '1 $baseCode = ${CurrencyFormatter.formatExchangeRate(rateFromBase)} $targetCode',
                      style: TextStyle(
                        fontSize: 12,
                        color: subtitleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      CurrencyFormatter.formatCurrency(
                        inverseRate,
                        currencyCode: baseCode,
                      ),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'per 1 $targetCode',
                      style: TextStyle(
                        fontSize: 11,
                        color: subtitleColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 16),
            Text(
              'Memuat kurs mata uang terbaru...',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor =
        isDark ? theme.colorScheme.onSurface : AppColors.textPrimary;
    final subtitleColor =
        isDark ? theme.colorScheme.onSurfaceVariant : AppColors.textSecondary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.expense.withValues(
                      alpha: isDark ? 0.22 : 0.12,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cloud_off_rounded,
                    color: AppColors.expense,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Gagal Memuat Kurs',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    color: subtitleColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
