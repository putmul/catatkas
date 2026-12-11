import 'package:catat_kas/config/app_theme.dart';
import 'package:catat_kas/widgets/budget_progress_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(home: Scaffold(body: child));
  }

  LinearProgressIndicator indicatorOf(WidgetTester tester) {
    return tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
  }

  Color colorOf(WidgetTester tester) {
    final indicator = indicatorOf(tester);
    return (indicator.valueColor as AlwaysStoppedAnimation<Color>).value;
  }

  testWidgets('menampilkan nominal dan progress normal', (tester) async {
    await tester.pumpWidget(
      wrap(
        const BudgetProgressCard(
          category: 'Makan',
          spent: 50000,
          limitAmount: 100000,
        ),
      ),
    );

    expect(find.text('Makan'), findsOneWidget);
    expect(find.text('Rp 50.000 / Rp 100.000'), findsOneWidget);
    expect(indicatorOf(tester).value, 0.5);
    expect(colorOf(tester), AppColors.secondary);
  });

  testWidgets('progress di atas 80 persen memakai warna warning', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const BudgetProgressCard(
          category: 'Makan',
          spent: 85000,
          limitAmount: 100000,
        ),
      ),
    );

    expect(colorOf(tester), AppColors.warning);
  });

  testWidgets('over budget memakai warna expense dan progress penuh', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const BudgetProgressCard(
          category: 'Makan',
          spent: 120000,
          limitAmount: 100000,
        ),
      ),
    );

    expect(colorOf(tester), AppColors.expense);
    expect(indicatorOf(tester).value, 1.0);
  });

  testWidgets('tanpa limit menampilkan belum diatur', (tester) async {
    await tester.pumpWidget(
      wrap(
        const BudgetProgressCard(category: 'Hiburan', spent: 0, limitAmount: 0),
      ),
    );

    expect(find.text('Belum diatur'), findsOneWidget);
    expect(indicatorOf(tester).value, 0);
  });

  testWidgets('teks anggaran tetap terbaca pada dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: BudgetProgressCard(
            category: 'Makan',
            spent: 50000,
            limitAmount: 100000,
          ),
        ),
      ),
    );

    final theme = AppTheme.dark;
    final title = tester.widget<Text>(find.text('Makan'));
    final amount = tester.widget<Text>(find.text('Rp 50.000 / Rp 100.000'));
    expect(title.style?.color, theme.colorScheme.onSurface);
    expect(amount.style?.color, theme.colorScheme.onSurfaceVariant);
  });
}
