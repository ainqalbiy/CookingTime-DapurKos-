import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/firebase_service.dart';

/// State autentikasi. Satu-satunya sumber kebenaran tentang siapa
/// yang sedang login di seluruh aplikasi.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _subscription = _service.userChanges.listen(
      _onUserChanged,
      onError: (Object _) {
        _isInitialized = true;
        notifyListeners();
      },
    );
  }

  final AppFirebaseService _service;
  StreamSubscription<User?>? _subscription;

  User? _user;
  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  String? get uid => _user?.uid;
  String? get email => _user?.email;

  /// False sampai Firebase selesai memeriksa sesi tersimpan.
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Nama untuk ditampilkan: nama lengkap, atau email jika nama kosong.
  String get displayLabel {
    final name = _user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return _user?.email ?? 'Pengguna';
  }

  void _onUserChanged(User? user) {
    _user = user;
    _isInitialized = true;
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      await _service.login(email: email.trim(), password: password);
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _messageFor(e.code);
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _user = await _service.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _messageFor(e.code);
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
      _setLoading(false);
      return false;
    }
  }

  /// Mengirim email atur ulang kata sandi.
  /// Mengembalikan null jika berhasil, atau pesan kesalahan jika gagal.
  /// Tidak mengubah status loading maupun pesan error halaman Masuk.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _service.sendPasswordReset(email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return 'Email belum terdaftar.';
      return _messageFor(e.code);
    } catch (_) {
      return 'Terjadi kesalahan. Silakan coba lagi.';
    }
  }

  Future<void> logout() async {
    await _service.logout();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-disabled':
        return 'Akun ini dinonaktifkan.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
      default:
        return 'Terjadi kesalahan ($code). Silakan coba lagi.';
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}