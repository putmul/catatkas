import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../config/app_theme.dart';

class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.category,
    required this.spent,
    required this.limitAmount,
    this.onTap,
    this.onDelete,
  });

  final String category;
  final double spent;
  final double limitAmount;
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
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Hapus anggaran',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.expense,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hasBudget
                    ? '${currency.format(spent)} / ${currency.format(limitAmount)}'
                    : 'Belum diatur',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: limitAmount <= 0 ? 0 : _ratio.clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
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
