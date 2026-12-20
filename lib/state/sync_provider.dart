import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/repository.dart';
import '../services/sync_manager.dart';

/// State sinkronisasi cloud. Dihubungkan ke AuthProvider lewat
/// ChangeNotifierProxyProvider yang memanggil [updateUser] saat akun
/// berganti. Sinkronisasi dimulai saat login dan dihentikan saat keluar.
class SyncProvider extends ChangeNotifier {
  SyncProvider(this._repository) {
    _repository.syncState.addListener(_onStateChanged);
  }

  final Repository _repository;
  String? _userId;
  bool _disposed = false;

  SyncState get state => _repository.syncState.value;

  /// Mengganti pengguna aktif. Dipanggil dari ProxyProvider saat proses
  /// build, jadi sinkronisasi dimulai setelah build selesai (microtask)
  /// agar tidak memicu pembaruan tampilan di tengah build.
  void updateUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;

    scheduleMicrotask(() {
      if (_disposed || userId != _userId) return;
      if (userId == null) {
        _repository.stopSync();
      } else {
        _repository.startSync(userId);
      }
    });
  }

  /// Sinkronkan sekarang. Bila sebelumnya gagal, listener dipulihkan dulu.
  Future<void> syncNow() async {
    if (state.status == SyncStatus.error) {
      _repository.restartSync();
      return;
    }
    await _repository.syncNow();
  }

  void _onStateChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _repository.syncState.removeListener(_onStateChanged);
    super.dispose();
  }
}