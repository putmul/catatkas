import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../utils/currency_formatter.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.category,
    required this.spent,
    required this.limitAmount,
    this.currencyCode = 'IDR',
    this.exchangeRate = 1,
    this.onTap,
    this.onDelete,
  });

  final String category;
  final double spent;
  final double limitAmount;
  final String currencyCode;
  final double exchangeRate;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  double get _ratio => limitAmount <= 0 ? 0 : spent / limitAmount;

  Color get _progressColor {
    if (limitAmount > 0 && spent > limitAmount) {
      return AppColors.expense;
    }
    if (_ratio > 0.8) {
      return AppColors.warning;
    }
    return AppColors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final titleColor = AppColors.textPrimaryOf(context);
    final subtitleColor = AppColors.textSecondaryOf(context);
    final hasBudget = limitAmount > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category,
                      style: AppType.itemTitle.copyWith(color: titleColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onDelete != null)
                    IconButton.filledTonal(
                      onPressed: onDelete,
                      tooltip: 'Hapus anggaran',
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.expense,
                        backgroundColor: AppColors.expense.withValues(
                          alpha: isDark ? 0.18 : 0.08,
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hasBudget
                    ? '${CurrencyFormatter.formatCurrency(spent * exchangeRate, currencyCode: currencyCode)} / ${CurrencyFormatter.formatCurrency(limitAmount * exchangeRate, currencyCode: currencyCode)}'
                    : 'Belum diatur',
                style: AppType.label.copyWith(color: subtitleColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: limitAmount <= 0 ? 0 : _ratio.clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
