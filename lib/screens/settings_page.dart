import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_routes.dart';
import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../services/local_db_service.dart';
import '../widgets/skeleton_loader.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _showLogoutIntegrationNotice(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final success = await auth.logout(
      clearLocalCache: LocalDbService.instance.clearAllData,
    );
    if (!context.mounted) return;
    if (success) {
      Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? 'Logout gagal.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = AppColors.textPrimaryOf(context);
    final subtitleColor = AppColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: auth.getProfile(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const ProfileCardSkeleton();
                }
                final profile = snapshot.data;
                final name =
                    profile?['name'] as String? ??
                    auth.user?.displayName ??
                    auth.user?.email ??
                    'Profil pengguna';
                final email =
                    profile?['email'] as String? ?? auth.user?.email ?? '';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: isDark ? 0.22 : 0.12,
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: AppType.itemTitle.copyWith(
                                  color: titleColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (email.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  style: AppType.label.copyWith(
                                    color: subtitleColor,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Preferensi',
              style: AppType.sectionTitle.copyWith(color: titleColor),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(
                      Icons.dark_mode_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      'Mode gelap',
                      style: AppType.itemTitle.copyWith(color: titleColor),
                    ),
                    subtitle: Text(
                      'Sesuaikan tampilan aplikasi.',
                      style: AppType.label.copyWith(
                        color: subtitleColor,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    value: theme.isDarkMode,
                    onChanged: theme.setDarkMode,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.payments_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      'Mata uang default',
                      style: AppType.itemTitle.copyWith(color: titleColor),
                    ),
                    subtitle: Text(
                      'Kurs ditampilkan mengikuti pilihan ini.',
                      style: AppType.label.copyWith(
                        color: subtitleColor,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: theme.defaultCurrency,
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        icon: Icon(
                          Icons.expand_more_rounded,
                          color: subtitleColor,
                        ),
                        style: AppType.itemTitle.copyWith(color: titleColor),
                        items: const [
                          DropdownMenuItem(value: 'IDR', child: Text('IDR')),
                          DropdownMenuItem(value: 'USD', child: Text('USD')),
                          DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                          DropdownMenuItem(value: 'JPY', child: Text('JPY')),
                          DropdownMenuItem(value: 'SGD', child: Text('SGD')),
                          DropdownMenuItem(value: 'MYR', child: Text('MYR')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          theme.setDefaultCurrency(value).then((updated) {
                            if (!context.mounted || updated) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Kurs mata uang belum tersedia. Coba lagi setelah data kurs dimuat.',
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            FilledButton.tonalIcon(
              onPressed: auth.isLoading
                  ? null
                  : () => _showLogoutIntegrationNotice(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.expense.withValues(
                  alpha: isDark ? 0.18 : 0.08,
                ),
                foregroundColor: AppColors.expense,
              ),
              icon: auth.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: Text(auth.isLoading ? 'Keluar...' : 'Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
