import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../services/firestore_service.dart';
import '../services/messaging_service.dart';

/// State notifikasi: izin, token perangkat, dan riwayat pesan.
///
/// Pendengar pesan aktif sejak provider dibuat. Izin dan penyimpanan token
/// dijalankan setelah pengguna login (lewat [updateUser]).
class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this._messaging, this._firestore) {
    _foregroundSub = _messaging.onForegroundMessage.listen(_onForeground);
    _openedSub = _messaging.onOpenedFromBackground.listen(_addToHistory);
    _tokenSub = _messaging.onTokenRefresh.listen(_onTokenRefresh);
    unawaited(_handleInitialMessage());
  }

  /// Jumlah maksimal riwayat yang disimpan di memori.
  static const int _maxHistory = 20;

  /// Batas waktu operasi Firestore agar tidak menahan alur pengguna.
  static const Duration _firestoreTimeout = Duration(seconds: 10);

  final AppMessagingService _messaging;
  final AppFirestoreService _firestore;

  StreamSubscription<AppNotification>? _foregroundSub;
  StreamSubscription<AppNotification>? _openedSub;
  StreamSubscription<String>? _tokenSub;

  // Pesan yang diterima saat aplikasi terbuka, untuk banner di layar.
  final StreamController<AppNotification> _foreground =
      StreamController<AppNotification>.broadcast();

  String? _userId;
  String? _token;
  NotificationPermission _permission = NotificationPermission.unknown;
  List<AppNotification> _history = const [];
  bool _disposed = false;

  /// Pesan yang masuk saat aplikasi terbuka.
  Stream<AppNotification> get foregroundMessages => _foreground.stream;

  NotificationPermission get permission => _permission;

  /// Token FCM perangkat ini (null bila belum tersedia).
  String? get token => _token;

  /// Riwayat notifikasi, yang terbaru di depan.
  List<AppNotification> get history => _history;

  /// Mengganti pengguna aktif. Dipanggil dari ProxyProvider saat proses
  /// build, jadi pekerjaannya dijalankan setelah build selesai (microtask).
  void updateUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;

    scheduleMicrotask(() {
      if (_disposed || userId != _userId) return;
      if (userId != null) unawaited(_start(userId));
    });
  }

  Future<void> _start(String userId) async {
    try {
      var granted = await _messaging.isPermissionGranted();
      if (!granted) granted = await _messaging.requestPermission();
      _permission =
          granted ? NotificationPermission.granted : NotificationPermission.denied;
      _notify();

      final token = await _messaging.getToken();
      if (_userId != userId) return;
      _token = token;
      _notify();
      // Hanya untuk pengujian FCM: tampil di terminal pada mode debug.
      if (kDebugMode) debugPrint('Token FCM: $token');
      if (token != null) await _saveToken(userId, token);
    } catch (e) {
      debugPrint('Gagal menyiapkan notifikasi: $e');
    }
  }

  /// Meminta izin notifikasi lagi (tombol di halaman Notifikasi).
  Future<void> requestPermission() async {
    try {
      final granted = await _messaging.requestPermission();
      _permission =
          granted ? NotificationPermission.granted : NotificationPermission.denied;
    } catch (e) {
      debugPrint('Gagal meminta izin notifikasi: $e');
    }
    _notify();
  }

  /// Melepas token perangkat dari akun yang sedang login. Dipanggil
  /// sebelum keluar, supaya notifikasi akun ini tidak sampai ke perangkat
  /// yang dipakai orang lain. Gagal atau offline tidak menghalangi keluar.
  Future<void> detachToken() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      await _firestore.clearFcmToken(userId).timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Gagal melepas token notifikasi: $e');
    }
  }

  Future<void> _saveToken(String userId, String token) async {
    try {
      await _firestore.saveFcmToken(userId, token).timeout(_firestoreTimeout);
    } catch (e) {
      debugPrint('Gagal menyimpan token notifikasi: $e');
    }
  }

  void _onTokenRefresh(String token) {
    _token = token;
    _notify();
    final userId = _userId;
    if (userId != null) unawaited(_saveToken(userId, token));
  }

  void _onForeground(AppNotification notification) {
    _addToHistory(notification);
    if (!_foreground.isClosed) _foreground.add(notification);
  }

  Future<void> _handleInitialMessage() async {
    try {
      final initial = await _messaging.getInitialNotification();
      if (initial != null) _addToHistory(initial);
    } catch (e) {
      debugPrint('Gagal membaca notifikasi awal: $e');
    }
  }

  void _addToHistory(AppNotification notification) {
    _history = [notification, ..._history].take(_maxHistory).toList();
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_foregroundSub?.cancel());
    unawaited(_openedSub?.cancel());
    unawaited(_tokenSub?.cancel());
    _foreground.close();
    super.dispose();
  }
}