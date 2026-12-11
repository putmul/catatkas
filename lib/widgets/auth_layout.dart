import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import 'catatkas_logo.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.footer,
    this.showBackButton = false,
  });

  final String title;
  final String subtitle;
  final Widget form;
  final Widget footer;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtitleColor = AppColors.textSecondaryOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [AppColors.darkAppBarStart, AppColors.darkScaffold]
                : [
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.bgLight,
                  ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - (AppSpacing.xl * 2),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.32 : 0.14,
                              ),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AuthHero(showBackButton: showBackButton),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.xxl,
                                AppSpacing.xxl,
                                AppSpacing.xxl,
                                AppSpacing.xl,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    style: AppType.balance.copyWith(
                                      fontSize: 26,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    subtitle,
                                    textAlign: TextAlign.center,
                                    style: AppType.bodySmall.copyWith(
                                      color: subtitleColor,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxl),
                                  form,
                                  const SizedBox(height: AppSpacing.sm),
                                  Align(
                                    alignment: Alignment.center,
                                    child: footer,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.showBackButton});

  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 174,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _AuthHeroPainter(isDark: isDark)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CatatkasLogo(size: 52, inverted: true),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Catatkas',
                  style: AppType.balance.copyWith(
                    fontSize: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Keuangan Mahasiswa',
                  style: AppType.bodySmall.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          if (showBackButton)
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              child: IconButton(
                onPressed: () => Navigator.maybePop(context),
                tooltip: 'Kembali',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.20),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
        ],
      ),
    );
  }
}

class _AuthHeroPainter extends CustomPainter {
  const _AuthHeroPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [AppColors.darkAppBarStart, AppColors.darkAppBarEnd]
            : const [AppColors.primary, Color(0xFF1565C0)],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    canvas.drawCircle(
      Offset(size.width * 0.10, size.height * 0.12),
      size.width * 0.26,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.10),
      size.width * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      Offset(size.width * 0.70, size.height * 0.78),
      size.width * 0.34,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      Offset(size.width * 0.94, size.height * 0.88),
      size.width * 0.24,
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    final wave = Path()
      ..moveTo(0, size.height * 0.72)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.48,
        size.width * 0.62,
        size.height * 0.94,
        size.width,
        size.height * 0.60,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
  }

  @override
  bool shouldRepaint(covariant _AuthHeroPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
