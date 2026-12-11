import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white12
            : AppColors.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: const [
        Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120),
                SizedBox(height: 16),
                SkeletonBox(width: 190, height: 28),
                SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: SkeletonBox(height: 58)),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonBox(height: 58)),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 16),
        SkeletonBox(width: 160, height: 20),
        SizedBox(height: 12),
        SkeletonBox(height: 76),
        SizedBox(height: 10),
        SkeletonBox(height: 76),
        SizedBox(height: 10),
        SkeletonBox(height: 76),
      ],
    );
  }
}

class BudgetSkeleton extends StatelessWidget {
  const BudgetSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120),
              SizedBox(height: 12),
              SkeletonBox(width: 190),
              SizedBox(height: 12),
              SkeletonBox(height: 8, radius: 6),
            ],
          ),
        ),
      ),
    );
  }
}
