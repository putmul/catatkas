import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/theme_provider.dart';
import '../services/local_db_service.dart';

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
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FutureBuilder<Map<String, dynamic>?>(
              future: auth.getProfile(),
              builder: (context, snapshot) {
                final profile = snapshot.data;
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(
                    profile?['name'] as String? ??
                        auth.user?.displayName ??
                        auth.user?.email ??
                        'Profil pengguna',
                  ),
                  subtitle: Text(
                    profile?['email'] as String? ?? auth.user?.email ?? '',
                  ),
                );
              },
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Mode gelap'),
              value: theme.isDarkMode,
              onChanged: theme.setDarkMode,
            ),
            ListTile(
              title: const Text('Mata uang default'),
              subtitle: Text(theme.defaultCurrency),
              trailing: DropdownButton<String>(
                value: theme.defaultCurrency,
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
            const SizedBox(height: 24),
            FilledButton.tonal(
              onPressed: auth.isLoading
                  ? null
                  : () => _showLogoutIntegrationNotice(context),
              child: auth.isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
