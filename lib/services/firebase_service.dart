import 'package:firebase_auth/firebase_auth.dart';

/// Pembungkus layanan Firebase milik CookingTime. Saat ini hanya
/// Authentication. Firestore dan FCM ditambahkan pada Tahap 9 dan 10.
///
/// Dinamai AppFirebaseService karena nama FirebaseService sudah dipakai
/// oleh package firebase_core.
class AppFirebaseService {
  AppFirebaseService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Mengalirkan perubahan status pengguna (login, logout, ubah profil).
  Stream<User?> get userChanges => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name);
    await user.reload();
    return _auth.currentUser ?? user;
  }

  Future<User> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user!;
  }

  /// Mengirim email berisi tautan untuk mengatur ulang kata sandi.
  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> logout() => _auth.signOut();
}