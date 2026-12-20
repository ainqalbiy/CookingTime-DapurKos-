import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../storage/database_helper.dart';
import 'firestore_service.dart';

/// Status sinkronisasi.
enum SyncStatus { idle, syncing, offline, error }

/// Keadaan sinkronisasi untuk ditampilkan.
class SyncState {
  const SyncState({
    this.status = SyncStatus.idle,
    this.pending = 0,
    this.lastSyncedAt,
  });

  final SyncStatus status;

  /// Jumlah perubahan lokal yang belum terkirim.
  final int pending;

  /// Waktu sinkronisasi terakhir yang berhasil.
  final DateTime? lastSyncedAt;

  SyncState copyWith({
    SyncStatus? status,
    int? pending,
    DateTime? lastSyncedAt,
  }) {
    return SyncState(
      status: status ?? this.status,
      pending: pending ?? this.pending,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

/// Menyinkronkan favorit dan catatan antara SQLite dan Firestore untuk satu
/// pengguna.
///
/// - Dorong: perubahan lokal yang `is_synced = 0` dikirim ke Firestore.
/// - Tarik: listener realtime Firestore diterapkan ke SQLite dengan aturan
///   last-write-wins (berdasarkan `updatedAt`).
///
/// Pemicu sinkronisasi: saat [start], setelah perubahan lokal, saat koneksi
/// kembali, dan lewat [syncNow].
class SyncManager {
  SyncManager({
    required this.database,
    required this.firestore,
    required this.connectivity,
    required this.onFavoritesChanged,
    required this.onNotesChanged,
  });

  final DatabaseHelper database;
  final AppFirestoreService firestore;
  final Connectivity connectivity;

  /// Dipanggil bila data favorit/catatan lokal berubah karena data dari cloud.
  final VoidCallback onFavoritesChanged;
  final VoidCallback onNotesChanged;

  /// Batas waktu mengirim satu dokumen.
  static const Duration _pushTimeout = Duration(seconds: 10);

  final ValueNotifier<SyncState> state = ValueNotifier(const SyncState());

  String? _userId;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<dynamic>? _favoritesSub;
  StreamSubscription<dynamic>? _notesSub;
  bool _syncing = false;
  bool _rerun = false;

  /// Mulai menyinkronkan data [userId].
  void start(String userId) {
    if (_userId == userId) return;
    stop();
    _userId = userId;

    _connectivitySub = connectivity.onConnectivityChanged.listen((results) {
      if (_isOnline(results)) {
        unawaited(syncNow());
      } else {
        unawaited(_publish(userId, SyncStatus.offline));
      }
    });

    _favoritesSub = firestore.watchFavorites(userId).listen(
          (remote) async {
            var changed = false;
            var needsPush = false;
            for (final favorite in remote) {
              if (_userId != userId) return;
              try {
                final result = await database.applyRemoteFavorite(favorite);
                if (result == RemoteApplyResult.applied) changed = true;
                if (result == RemoteApplyResult.localNewer) needsPush = true;
              } catch (e) {
                debugPrint('Gagal menerapkan favorit dari cloud: $e');
              }
            }
            if (changed) onFavoritesChanged();
            if (needsPush) unawaited(syncNow());
          },
          onError: _onRemoteError,
        );

    _notesSub = firestore.watchNotes(userId).listen(
          (remote) async {
            var changed = false;
            var needsPush = false;
            for (final note in remote) {
              if (_userId != userId) return;
              try {
                final result = await database.applyRemoteNote(note);
                if (result == RemoteApplyResult.applied) changed = true;
                if (result == RemoteApplyResult.localNewer) needsPush = true;
              } catch (e) {
                debugPrint('Gagal menerapkan catatan dari cloud: $e');
              }
            }
            if (changed) onNotesChanged();
            if (needsPush) unawaited(syncNow());
          },
          onError: _onRemoteError,
        );

    unawaited(syncNow());
  }

  /// Berhenti menyinkronkan (misalnya saat pengguna keluar).
  void stop() {
    unawaited(_connectivitySub?.cancel());
    unawaited(_favoritesSub?.cancel());
    unawaited(_notesSub?.cancel());
    _connectivitySub = null;
    _favoritesSub = null;
    _notesSub = null;
    _userId = null;
    state.value = const SyncState();
  }

  /// Memulai ulang sinkronisasi untuk pengguna yang sama (memulihkan
  /// listener yang berhenti karena kesalahan).
  void restart() {
    final userId = _userId;
    if (userId == null) return;
    stop();
    start(userId);
  }

  /// Mengirim perubahan lokal ke cloud. Hanya satu proses berjalan; bila ada
  /// permintaan saat proses berjalan, proses diulang setelah selesai.
  Future<void> syncNow() async {
    if (_userId == null) return;
    if (_syncing) {
      _rerun = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _rerun = false;
        final userId = _userId;
        if (userId == null) break;
        await _runOnce(userId);
      } while (_rerun);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _runOnce(String userId) async {
    if (!await _checkOnline()) {
      await _publish(userId, SyncStatus.offline);
      return;
    }

    state.value = state.value.copyWith(status: SyncStatus.syncing);

    final favoritesOk = await _pushFavorites(userId);
    final notesOk = favoritesOk && await _pushNotes(userId);
    if (_userId != userId) return;

    final pending = await _countPending(userId);
    final ok = favoritesOk && notesOk;
    state.value = SyncState(
      status: ok ? SyncStatus.idle : SyncStatus.error,
      pending: pending,
      lastSyncedAt: ok ? DateTime.now() : state.value.lastSyncedAt,
    );
  }

  /// Mengirim favorit yang belum terkirim. Berhenti pada kegagalan pertama
  /// (kemungkinan besar masalah koneksi).
  Future<bool> _pushFavorites(String userId) async {
    final pending = await database.getPendingFavorites(userId);
    for (final favorite in pending) {
      if (_userId != userId) return false;
      try {
        await firestore.setFavorite(favorite).timeout(_pushTimeout);
        await database.markFavoriteSynced(
          userId,
          favorite.recipeId,
          favorite.updatedAt.millisecondsSinceEpoch,
        );
      } catch (e) {
        debugPrint('Gagal mengirim favorit ${favorite.recipeId}: $e');
        return false;
      }
    }
    return true;
  }

  Future<bool> _pushNotes(String userId) async {
    final pending = await database.getPendingNotes(userId);
    for (final note in pending) {
      if (_userId != userId) return false;
      try {
        await firestore.setNote(note).timeout(_pushTimeout);
        await database.markNoteSynced(
          userId,
          note.id,
          note.updatedAt.millisecondsSinceEpoch,
        );
      } catch (e) {
        debugPrint('Gagal mengirim catatan ${note.id}: $e');
        return false;
      }
    }
    return true;
  }

  Future<void> _publish(String userId, SyncStatus status) async {
    final pending = await _countPending(userId);
    if (_userId != userId) return;
    state.value = state.value.copyWith(status: status, pending: pending);
  }

  Future<int> _countPending(String userId) async {
    try {
      return await database.countPending(userId);
    } catch (e) {
      debugPrint('Gagal menghitung perubahan tertunda: $e');
      return state.value.pending;
    }
  }

  Future<bool> _checkOnline() async {
    try {
      return _isOnline(await connectivity.checkConnectivity());
    } catch (e) {
      // Bila gagal memeriksa, coba saja mengirim.
      return true;
    }
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  void _onRemoteError(Object error) {
    debugPrint('Listener Firestore gagal: $error');
    state.value = state.value.copyWith(status: SyncStatus.error);
  }

  void dispose() {
    stop();
    state.dispose();
  }
}