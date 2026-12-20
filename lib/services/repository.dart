import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/favorite.dart';
import '../models/recipe.dart';
import '../models/recipe_note.dart';
import '../storage/database_helper.dart';
import 'firestore_service.dart';
import 'recipe_service.dart';
import 'sync_manager.dart';

/// Pintu data untuk data pribadi pengguna: favorit dan catatan.
///
/// Semua perubahan ditulis ke SQLite terlebih dahulu (local-first), lalu
/// diumumkan lewat aliran `watch...` sehingga seluruh tampilan ikut
/// diperbarui, dan dikirim ke Firestore oleh [SyncManager]. Data dari
/// Firestore diterapkan ke SQLite dan diumumkan lewat aliran yang sama.
class Repository {
  Repository(
    this._database,
    this._recipeService, {
    required AppFirestoreService firestore,
    required Connectivity connectivity,
  }) {
    _sync = SyncManager(
      database: _database,
      firestore: firestore,
      connectivity: connectivity,
      onFavoritesChanged: () => _notify(_favoriteChanges),
      onNotesChanged: () => _notify(_noteChanges),
    );
  }

  final DatabaseHelper _database;
  final RecipeService _recipeService;
  final Uuid _uuid = const Uuid();
  late final SyncManager _sync;

  // Sinyal "data berubah". Setiap pendengar membaca ulang database.
  final StreamController<void> _favoriteChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _noteChanges =
      StreamController<void>.broadcast();

  // ---------------------------------------------------------------------
  // Sinkronisasi
  // ---------------------------------------------------------------------

  /// Keadaan sinkronisasi terkini.
  ValueListenable<SyncState> get syncState => _sync.state;

  /// Mulai menyinkronkan data [userId] dengan cloud.
  void startSync(String userId) => _sync.start(userId);

  /// Berhenti menyinkronkan (pengguna keluar).
  void stopSync() => _sync.stop();

  /// Memulai ulang sinkronisasi (memulihkan listener yang gagal).
  void restartSync() => _sync.restart();

  /// Mengirim perubahan lokal ke cloud sekarang.
  Future<void> syncNow() => _sync.syncNow();

  void _requestSync() => unawaited(_sync.syncNow());

  // ---------------------------------------------------------------------
  // Aliran
  // ---------------------------------------------------------------------

  /// Mengalirkan hasil [read] segera setelah didengarkan dan setiap kali
  /// [changes] memberi sinyal.
  Stream<List<T>> _watch<T>(
    StreamController<void> changes,
    Future<List<T>> Function() read,
  ) {
    late final StreamController<List<T>> controller;
    StreamSubscription<void>? subscription;

    Future<void> emit() async {
      try {
        final data = await read();
        if (!controller.isClosed) controller.add(data);
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<List<T>>(
      onListen: () {
        // Berlangganan dulu, baru membaca data awal, agar tidak ada
        // perubahan yang terlewat.
        subscription = changes.stream.listen((_) => emit());
        emit();
      },
      onCancel: () async {
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  // ---------------------------------------------------------------------
  // Favorit
  // ---------------------------------------------------------------------

  /// Mengalirkan daftar favorit [userId].
  Stream<List<Favorite>> watchFavorites(String userId) {
    return _watch(_favoriteChanges, () => _database.getFavorites(userId));
  }

  /// Menyimpan [recipe] sebagai favorit [userId]. Bila resep masih
  /// ringkasan, datanya dilengkapi di latar belakang agar detailnya bisa
  /// dibuka saat offline.
  Future<void> addFavorite(String userId, Recipe recipe) async {
    await _database.upsertFavorite(userId, recipe);
    _notify(_favoriteChanges);
    _requestSync();
    if (!recipe.hasDetails) {
      unawaited(_completeFavorite(userId, recipe));
    }
  }

  /// Menghapus favorit.
  Future<void> removeFavorite(String userId, String recipeId) async {
    await _database.markFavoriteDeleted(userId, recipeId);
    _notify(_favoriteChanges);
    _requestSync();
  }

  /// Mengunduh data lengkap resep lalu memperbarui favorit. Gagal tanpa
  /// internet itu wajar, dan favorit tetap tersimpan dalam bentuk ringkasan.
  Future<void> _completeFavorite(String userId, Recipe recipe) async {
    try {
      final full = await _recipeService.lookup(recipe.id);
      if (full == null) return;
      await _database.updateFavoriteRecipe(userId, full);
      _notify(_favoriteChanges);
      _requestSync();
    } on RecipeApiException {
      // Tanpa internet: dibiarkan sebagai ringkasan.
    } catch (e) {
      debugPrint('Gagal melengkapi favorit ${recipe.id}: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Catatan
  // ---------------------------------------------------------------------

  /// Mengalirkan catatan [userId]. Bila [recipeId] diberikan, hanya catatan
  /// untuk resep itu.
  Stream<List<RecipeNote>> watchNotes(String userId, {String? recipeId}) {
    return _watch(
      _noteChanges,
      () => _database.getNotes(userId, recipeId: recipeId),
    );
  }

  /// Membuat catatan baru untuk [recipe].
  Future<void> addNote(String userId, Recipe recipe, String content) async {
    final now = DateTime.now();
    await _database.insertNote(
      RecipeNote(
        id: _uuid.v4(),
        userId: userId,
        recipeId: recipe.id,
        recipeName: recipe.name,
        content: content.trim(),
        createdAt: now,
        updatedAt: now,
      ),
    );
    _notify(_noteChanges);
    _requestSync();
  }

  /// Mengubah isi catatan.
  Future<void> updateNote(String userId, String noteId, String content) async {
    await _database.updateNoteContent(userId, noteId, content.trim());
    _notify(_noteChanges);
    _requestSync();
  }

  /// Menghapus catatan.
  Future<void> deleteNote(String userId, String noteId) async {
    await _database.markNoteDeleted(userId, noteId);
    _notify(_noteChanges);
    _requestSync();
  }

  void _notify(StreamController<void> controller) {
    if (!controller.isClosed) controller.add(null);
  }

  void dispose() {
    _sync.dispose();
    _favoriteChanges.close();
    _noteChanges.close();
  }
}