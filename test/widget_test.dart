import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_kas/config/app_theme.dart';

void main() {
  test('light theme preserves the PRD primary color', () {
    expect(AppTheme.light.colorScheme.primary, AppColors.primary);
    expect(AppColors.primary, const Color(0xFF1E88E5));
  });
}
