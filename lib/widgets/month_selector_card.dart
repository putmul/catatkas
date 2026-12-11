import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class MonthSelectorCard extends StatelessWidget {
  const MonthSelectorCard({
    super.key,
    required this.periodLabel,
    required this.onPrevious,
    required this.onNext,
  });

  final String periodLabel;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.textPrimaryOf(context);
    final disabledColor = AppColors.textSecondaryOf(context)
        .withValues(alpha: 0.38);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              tooltip: 'Bulan sebelumnya',
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      periodLabel,
                      textAlign: TextAlign.center,
                      style: AppType.cardTitle.copyWith(color: textColor),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onNext,
              tooltip: 'Bulan berikutnya',
              disabledColor: disabledColor,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
