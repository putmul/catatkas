import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import 'firebase_options.dart';
import 'config/app_routes.dart';
import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/budget_page.dart';
import 'screens/currency_page.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'screens/register_page.dart';
import 'screens/settings_page.dart';
import 'screens/transaction_form_page.dart';
import 'services/auth_service.dart';
import 'services/prefs_service.dart';

// init firebase sudah masuk
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefsService = PrefsService();
  final themeProvider = ThemeProvider(prefsService);
  await themeProvider.loadPreferences();
  runApp(MyApp(themeProvider: themeProvider));
  unawaited(themeProvider.refreshRates());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.themeProvider});
  final ThemeProvider? themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) {
            final provider = themeProvider ?? ThemeProvider(PrefsService());
            if (themeProvider == null) {
              provider.loadPreferences().then((_) => provider.refreshRates());
            }
            return provider;
          },
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          final uid = auth.user?.uid;
          if (uid == null) {
            return _AppNavigator(isAuthenticated: false);
          }
          return ChangeNotifierProvider(
            key: ValueKey(uid),
            create: (_) => FinanceProvider(uid: uid),
            child: const _AuthenticatedApp(),
          );
        },
      ),
    );
  }
}

class _AuthenticatedApp extends StatelessWidget {
  const _AuthenticatedApp();
  @override
  Widget build(BuildContext context) {
    return const _AppNavigator(isAuthenticated: true);
  }
}

class _AppNavigator extends StatelessWidget {
  const _AppNavigator({required this.isAuthenticated});

  final bool isAuthenticated;

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, theme, _) => MaterialApp(
        title: 'Catatkas',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: theme.themeMode,
        initialRoute: isAuthenticated ? AppRoutes.home : AppRoutes.login,
        onGenerateRoute: (settings) {
          final page = switch (settings.name) {
            AppRoutes.login => const LoginPage(),
            AppRoutes.register => const RegisterPage(),
            AppRoutes.home => const HomePage(),
            AppRoutes.transactionForm => const TransactionFormPage(),
            AppRoutes.budget => const BudgetPage(),
            AppRoutes.currency => const CurrencyPage(),
            AppRoutes.settings => const SettingsPage(),
            _ => null,
          };
          if (page == null) return null;
          return MaterialPageRoute<void>(
            builder: (_) => page,
            settings: settings,
          );
        },
      ),
    );
  }
}
