import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService) {
    _user = _authService.currentUser;
    _subscription = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final AuthService _authService;
  late final StreamSubscription<User?> _subscription;
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _run(() async {
      await _authService.register(name: name, email: email, password: password);
    });
  }

  Future<bool> login({required String email, required String password}) async {
    return _run(() async {
      await _authService.login(email: email, password: password);
    });
  }

  Future<Map<String, dynamic>?> getProfile() {
    final uid = _user?.uid;
    if (uid == null) return Future.value(null);
    return _authService.getProfile(uid);
  }

  /// The caller must clear Helga's SQLite transactions/budgets before sign-out.
  Future<bool> logout({
    required Future<void> Function() clearLocalCache,
  }) async {
    return _run(() async {
      await clearLocalCache();
      await _authService.logout();
    });
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (error) {
      _errorMessage = switch (error.code) {
        'email-already-in-use' => 'Email sudah terdaftar.',
        'invalid-email' => 'Format email tidak valid.',
        'weak-password' => 'Kata sandi terlalu lemah.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'Email atau kata sandi salah.',
        'network-request-failed' => 'Periksa koneksi internet Anda.',
        _ => error.message ?? 'Autentikasi gagal. Coba lagi.',
      };
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
