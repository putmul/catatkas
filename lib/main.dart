import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'config/app_routes.dart';
import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/login_page.dart';
import 'screens/register_page.dart';
import 'screens/settings_page.dart';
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
            if (themeProvider == null) provider.loadPreferences();
            return provider;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'Catatkas',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.themeMode,
          initialRoute: firebase_auth.FirebaseAuth.instance.currentUser == null
              ? AppRoutes.login
              : AppRoutes.home,
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case AppRoutes.login:
                return MaterialPageRoute<void>(
                  builder: (_) => const LoginPage(),
                  settings: settings,
                );
              case AppRoutes.register:
                return MaterialPageRoute<bool>(
                  builder: (_) => const RegisterPage(),
                  settings: settings,
                );
              case AppRoutes.settings:
                return MaterialPageRoute<void>(
                  builder: (_) => const SettingsPage(),
                  settings: settings,
                );
              case AppRoutes.home:
              case AppRoutes.transactionForm:
              case AppRoutes.budget:
              case AppRoutes.currency:
                return MaterialPageRoute<void>(
                  builder: (_) => _PendingRoutePage(routeName: settings.name!),
                  settings: settings,
                );
              default:
                return null;
            }
          },
        ),
      ),
    );
  }
}

class _PendingRoutePage extends StatelessWidget {
  const _PendingRoutePage({required this.routeName});
  final String routeName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Halaman $routeName belum diintegrasikan.')),
    );
  }
}
