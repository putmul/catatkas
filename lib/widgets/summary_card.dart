import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../utils/currency_formatter.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
    this.periodLabel,
    this.currencyCode = 'IDR',
    this.exchangeRate = 1,
    this.onTap,
  });

  final double balance;
  final double totalIncome;
  final double totalExpense;
  final String? periodLabel;
  final String currencyCode;
  final double exchangeRate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isCompact = screenWidth < 360;
    final cardPadding = isCompact ? 14.0 : 16.0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.card),
      elevation: isDark ? 2 : 3,
      shadowColor: AppColors.primary.withValues(alpha: 0.25),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppGradients.primary(context),
              ),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -28,
                  right: -24,
                  child: IgnorePointer(
                    child: Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -36,
                  left: -20,
                  child: IgnorePointer(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Saldo Utama',
                              style: AppType.bodySmall.copyWith(
                                color: Colors.white70,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (periodLabel != null &&
                              periodLabel!.trim().isNotEmpty) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 150),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  periodLabel!.trim(),
                                  textAlign: TextAlign.right,
                                  style: AppType.label.copyWith(
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.formatCurrency(
                          balance * exchangeRate,
                          currencyCode: currencyCode,
                        ),
                        style: AppType.balance.copyWith(color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: isCompact ? 12 : 16),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'Pemasukan',
                              amountText: CurrencyFormatter.formatCurrency(
                                totalIncome * exchangeRate,
                                currencyCode: currencyCode,
                              ),
                              icon: Icons.arrow_downward_rounded,
                              badgeColor: AppColors.income,
                              isCompact: isCompact,
                            ),
                          ),
                          SizedBox(width: isCompact ? 8 : 12),
                          Expanded(
                            child: _MetricTile(
                              label: 'Pengeluaran',
                              amountText: CurrencyFormatter.formatCurrency(
                                totalExpense * exchangeRate,
                                currencyCode: currencyCode,
                              ),
                              icon: Icons.arrow_upward_rounded,
                              badgeColor: AppColors.expense,
                              isCompact: isCompact,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.badgeColor,
    required this.isCompact,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color badgeColor;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 10 : 12,
        vertical: isCompact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: isCompact ? 28 : 32,
            height: isCompact ? 28 : 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: isCompact ? 16 : 18, color: badgeColor),
          ),
          SizedBox(width: isCompact ? 8 : 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppType.label.copyWith(
                    color: Colors.white70,
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  amountText,
                  style: AppType.itemTitle.copyWith(
                    fontSize: isCompact ? 13 : 14,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
