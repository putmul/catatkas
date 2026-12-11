import 'package:flutter/material.dart';

import '../config/app_theme.dart';

class CatatkasLogo extends StatelessWidget {
  const CatatkasLogo({
    super.key,
    this.size = 64,
    this.inverted = false,
    this.showShadow = true,
  });

  final double size;
  final bool inverted;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: inverted
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: AppGradients.primary(context),
              ),
        color: inverted ? Colors.white : null,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: Icon(
        Icons.account_balance_wallet_rounded,
        size: size * 0.5,
        color: inverted ? AppColors.primary : Colors.white,
      ),
    );
  }
}
