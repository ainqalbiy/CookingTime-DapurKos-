import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/favorite.dart';
import '../models/recipe.dart';
import '../storage/database_helper.dart';
import 'recipe_service.dart';

/// Pintu data untuk data pribadi pengguna (saat ini: favorit).
///
/// Semua perubahan ditulis ke SQLite terlebih dahulu (local-first), lalu
/// diumumkan lewat [watchFavorites] sehingga seluruh tampilan ikut
/// diperbarui. Sinkronisasi ke Firestore ditambahkan pada Tahap 9 di
/// lapisan ini, tanpa mengubah provider maupun halaman.
class Repository {
  Repository(this._database, this._recipeService);

  final DatabaseHelper _database;
  final RecipeService _recipeService;

  // Sinyal "data favorit berubah". Setiap pendengar membaca ulang database.
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Mengalirkan daftar favorit [userId]: segera setelah didengarkan dan
  /// setiap kali data favorit berubah.
  Stream<List<Favorite>> watchFavorites(String userId) {
    late final StreamController<List<Favorite>> controller;
    StreamSubscription<void>? subscription;

    Future<void> emit() async {
      try {
        final favorites = await _database.getFavorites(userId);
        if (!controller.isClosed) controller.add(favorites);
      } catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<List<Favorite>>(
      onListen: () {
        // Berlangganan dulu, baru membaca data awal, agar tidak ada
        // perubahan yang terlewat.
        subscription = _changes.stream.listen((_) => emit());
        emit();
      },
      onCancel: () async {
        await subscription?.cancel();
      },
    );
    return controller.stream;
  }

  /// Menyimpan [recipe] sebagai favorit [userId]. Bila resep masih
  /// ringkasan, datanya dilengkapi di latar belakang agar detailnya bisa
  /// dibuka saat offline.
  Future<void> addFavorite(String userId, Recipe recipe) async {
    await _database.upsertFavorite(userId, recipe);
    _notifyChanged();
    if (!recipe.hasDetails) {
      unawaited(_completeFavorite(userId, recipe));
    }
  }

  /// Menghapus favorit.
  Future<void> removeFavorite(String userId, String recipeId) async {
    await _database.markFavoriteDeleted(userId, recipeId);
    _notifyChanged();
  }

  /// Mengunduh data lengkap resep lalu memperbarui favorit. Gagal tanpa
  /// internet itu wajar, dan favorit tetap tersimpan dalam bentuk ringkasan.
  Future<void> _completeFavorite(String userId, Recipe recipe) async {
    try {
      final full = await _recipeService.lookup(recipe.id);
      if (full == null) return;
      await _database.updateFavoriteRecipe(userId, full);
      _notifyChanged();
    } on RecipeApiException {
      // Tanpa internet: dibiarkan sebagai ringkasan.
    } catch (e) {
      debugPrint('Gagal melengkapi favorit ${recipe.id}: $e');
    }
  }

  void _notifyChanged() {
    if (!_changes.isClosed) _changes.add(null);
  }

  void dispose() {
    _changes.close();
  }
}