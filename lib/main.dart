import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'config/app_routes.dart';
import 'config/app_theme.dart';

// Contoh fungsi untuk membuat akun
Future<UserCredential> register(String email, String password) async {
  return FirebaseAuth.instance.createUserWithEmailAndPassword(
    email: email,
    password: password,
  );
}

// Login
Future<UserCredential> login(String email, String password) async {
  return FirebaseAuth.instance.signInWithEmailAndPassword(
    email: email,
    password: password,
  );
}

// init firebase sudah masuk
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    // routing ikut app_routes.dart
    return MaterialApp(
  title: 'Catatkas',
  theme: AppTheme.light,
  initialRoute: AppRoutes.login,
  routes: {
    // contoh routing:
    // AppRoutes.login: (_) => const LoginPage(),
    // AppRoutes.register: (_) => const RegisterPage(),
    // AppRoutes.home: (_) => const HomePage(),
    // Tambahkan route lain saat halamannya sudah dibuat.
  },
);
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: [
            const Text('Catatkas'),
          ],
        ),
      ),
    );
  }
}
