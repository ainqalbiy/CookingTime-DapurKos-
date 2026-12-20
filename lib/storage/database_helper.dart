import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/favorite.dart';
import '../models/recipe.dart';
import '../models/recipe_note.dart';
import '../models/recipe_search_result.dart';

/// Hasil penerapan satu dokumen dari cloud ke database lokal.
enum RemoteApplyResult {
  /// Tidak ada perubahan lokal.
  ignored,

  /// Data lokal diperbarui dari cloud (tampilan perlu dimuat ulang).
  applied,

  /// Data lokal lebih baru dari cloud (perlu dikirim ke cloud).
  localNewer,
}

/// Pengelola database SQLite lokal CookingTime.
///
/// Versi 1: tabel `recipe_cache`.
/// Versi 2: tabel `favorites`.
/// Versi 3: tabel `notes`.
///
/// Skema `recipe_cache` (hasil pencarian terakhir untuk mode offline):
/// - id: id resep (kunci utama)
/// - position: urutan resep pada hasil pencarian
/// - json: data resep (format kunci TheMealDB)
/// - search_query: kata kunci pencarian yang menghasilkan data ini
/// - search_category: kategori terpilih saat pencarian (boleh kosong)
/// - cached_at: waktu penyimpanan (milidetik sejak epoch)
///
/// Skema `favorites` (kunci utama: user_id + recipe_id):
/// - user_id: UID pemilik
/// - recipe_id: id resep
/// - recipe_json: data resep lengkap
/// - saved_at, updated_at: waktu (milidetik sejak epoch)
/// - is_synced: 1 bila perubahan terakhir sudah dikirim ke cloud
/// - is_deleted: 1 bila sudah dihapus pengguna (penanda untuk sinkronisasi)
///
/// Skema `notes` (kunci utama: id UUID):
/// - id: id unik catatan
/// - user_id: UID pemilik
/// - recipe_id, recipe_name: resep yang dicatat
/// - content: isi catatan
/// - created_at, updated_at: waktu (milidetik sejak epoch)
/// - is_synced, is_deleted: seperti pada `favorites`
class DatabaseHelper {
  /// [databasePath] opsional, dipakai pengujian (mis. database di memori).
  /// Bila kosong, database disimpan di folder database bawaan aplikasi.
  DatabaseHelper({this.databasePath});

  static const String _fileName = 'cookingtime.db';
  static const int _version = 3;

  static const String recipeCacheTable = 'recipe_cache';
  static const String favoritesTable = 'favorites';
  static const String notesTable = 'notes';

  final String? databasePath;
  Future<Database>? _opening;

  Future<Database> get _db => _opening ??= _open();

  Future<Database> _open() async {
    final path = databasePath ?? p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: _version,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createRecipeCache(db);
    await _createFavorites(db);
    await _createNotes(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await _createFavorites(db);
    if (oldVersion < 3) await _createNotes(db);
  }

  Future<void> _createRecipeCache(Database db) async {
    await db.execute('''
      CREATE TABLE $recipeCacheTable (
        id TEXT PRIMARY KEY,
        position INTEGER NOT NULL,
        json TEXT NOT NULL,
        search_query TEXT NOT NULL,
        search_category TEXT,
        cached_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _createFavorites(Database db) async {
    await db.execute('''
      CREATE TABLE $favoritesTable (
        user_id TEXT NOT NULL,
        recipe_id TEXT NOT NULL,
        recipe_json TEXT NOT NULL,
        saved_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, recipe_id)
      )
    ''');
  }

  Future<void> _createNotes(Database db) async {
    await db.execute('''
      CREATE TABLE $notesTable (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        recipe_id TEXT NOT NULL,
        recipe_name TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_notes_user_recipe ON $notesTable (user_id, recipe_id)',
    );
  }

  // ---------------------------------------------------------------------
  // Cache hasil pencarian
  // ---------------------------------------------------------------------

  /// Mengganti seluruh isi cache dengan [recipes] (hasil pencarian terakhir)
  /// dalam satu transaksi.
  Future<void> replaceRecipeCache(
    List<Recipe> recipes, {
    required String query,
    String? category,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      await txn.delete(recipeCacheTable);

      final batch = txn.batch();
      for (var i = 0; i < recipes.length; i++) {
        final recipe = recipes[i];
        batch.insert(
          recipeCacheTable,
          {
            'id': recipe.id,
            'position': i,
            'json': jsonEncode(recipe.toJson()),
            'search_query': query,
            'search_category': category,
            'cached_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Membaca hasil pencarian terakhir dari cache, atau null bila kosong.
  Future<RecipeSearchResult?> readRecipeCache() async {
    final db = await _db;
    final rows = await db.query(recipeCacheTable, orderBy: 'position ASC');
    if (rows.isEmpty) return null;

    final recipes = <Recipe>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row['json'] as String);
        if (decoded is Map<String, dynamic>) {
          recipes.add(Recipe.fromJson(decoded));
        }
      } on FormatException {
        continue;
      }
    }
    if (recipes.isEmpty) return null;

    return RecipeSearchResult(
      recipes: recipes,
      query: (rows.first['search_query'] as String?) ?? '',
      category: rows.first['search_category'] as String?,
      fromCache: true,
    );
  }

  /// Mengosongkan cache resep.
  Future<void> clearRecipeCache() async {
    final db = await _db;
    await db.delete(recipeCacheTable);
  }

  // ---------------------------------------------------------------------
  // Favorit
  // ---------------------------------------------------------------------

  /// Favorit milik [userId] (tanpa yang sudah dihapus), terbaru di depan.
  Future<List<Favorite>> getFavorites(String userId) async {
    final db = await _db;
    final rows = await db.query(
      favoritesTable,
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
      orderBy: 'saved_at DESC',
    );
    return _parseFavorites(rows);
  }

  /// Menyimpan [recipe] sebagai favorit [userId]. Bila sebelumnya sudah
  /// pernah disimpan (atau dihapus), barisnya diganti dan diaktifkan lagi.
  Future<void> upsertFavorite(String userId, Recipe recipe) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert(
      favoritesTable,
      {
        'user_id': userId,
        'recipe_id': recipe.id,
        'recipe_json': jsonEncode(recipe.toJson()),
        'saved_at': now,
        'updated_at': now,
        'is_synced': 0,
        'is_deleted': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Menandai favorit sebagai dihapus (baris dipertahankan untuk sinkronisasi).
  Future<void> markFavoriteDeleted(String userId, String recipeId) async {
    final db = await _db;
    await db.update(
      favoritesTable,
      {
        'is_deleted': 1,
        'is_synced': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'user_id = ? AND recipe_id = ?',
      whereArgs: [userId, recipeId],
    );
  }

  /// Memperbarui data resep pada favorit yang masih aktif (misalnya dari
  /// ringkasan menjadi lengkap). Favorit yang sudah dihapus tidak berubah.
  Future<void> updateFavoriteRecipe(String userId, Recipe recipe) async {
    final db = await _db;
    await db.update(
      favoritesTable,
      {
        'recipe_json': jsonEncode(recipe.toJson()),
        'is_synced': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'user_id = ? AND recipe_id = ? AND is_deleted = 0',
      whereArgs: [userId, recipe.id],
    );
  }

  // ---------------------------------------------------------------------
  // Favorit: sinkronisasi
  // ---------------------------------------------------------------------

  /// Favorit yang belum dikirim ke cloud (termasuk yang sudah dihapus).
  Future<List<Favorite>> getPendingFavorites(String userId) async {
    final db = await _db;
    final rows = await db.query(
      favoritesTable,
      where: 'user_id = ? AND is_synced = 0',
      whereArgs: [userId],
    );
    return _parseFavorites(rows);
  }

  /// Menandai favorit sudah terkirim, hanya bila barisnya tidak berubah
  /// sejak dikirim (updated_at sama).
  Future<void> markFavoriteSynced(
    String userId,
    String recipeId,
    int updatedAt,
  ) async {
    final db = await _db;
    await db.update(
      favoritesTable,
      {'is_synced': 1},
      where: 'user_id = ? AND recipe_id = ? AND updated_at = ?',
      whereArgs: [userId, recipeId, updatedAt],
    );
  }

  /// Menerapkan dokumen favorit dari cloud dengan aturan last-write-wins.
  Future<RemoteApplyResult> applyRemoteFavorite(Favorite remote) async {
    final db = await _db;
    return db.transaction<RemoteApplyResult>((txn) async {
      final rows = await txn.query(
        favoritesTable,
        where: 'user_id = ? AND recipe_id = ?',
        whereArgs: [remote.userId, remote.recipeId],
        limit: 1,
      );
      final remoteUpdated = remote.updatedAt.millisecondsSinceEpoch;

      if (rows.isEmpty) {
        // Penanda hapus untuk data yang tidak ada di sini: abaikan.
        if (remote.isDeleted) return RemoteApplyResult.ignored;
        await txn.insert(
          favoritesTable,
          _favoriteValues(remote),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return RemoteApplyResult.applied;
      }

      final localUpdated = rows.first['updated_at'] as int;
      final localSynced = (rows.first['is_synced'] as int? ?? 0) == 1;
      final where = 'user_id = ? AND recipe_id = ?';
      final whereArgs = [remote.userId, remote.recipeId];

      if (remoteUpdated > localUpdated) {
        await txn.update(
          favoritesTable,
          _favoriteValues(remote),
          where: where,
          whereArgs: whereArgs,
        );
        return RemoteApplyResult.applied;
      }
      if (remoteUpdated == localUpdated) {
        if (!localSynced) {
          await txn.update(
            favoritesTable,
            {'is_synced': 1},
            where: where,
            whereArgs: whereArgs,
          );
        }
        return RemoteApplyResult.ignored;
      }

      // Data lokal lebih baru: pastikan ditandai belum terkirim.
      if (localSynced) {
        await txn.update(
          favoritesTable,
          {'is_synced': 0},
          where: where,
          whereArgs: whereArgs,
        );
      }
      return RemoteApplyResult.localNewer;
    });
  }

  List<Favorite> _parseFavorites(List<Map<String, Object?>> rows) {
    final favorites = <Favorite>[];
    for (final row in rows) {
      try {
        favorites.add(Favorite.fromMap(row));
      } on FormatException {
        continue;
      } on TypeError {
        continue;
      }
    }
    return favorites;
  }

  Map<String, Object?> _favoriteValues(Favorite favorite) => {
        'user_id': favorite.userId,
        'recipe_id': favorite.recipeId,
        'recipe_json': jsonEncode(favorite.recipe.toJson()),
        'saved_at': favorite.savedAt.millisecondsSinceEpoch,
        'updated_at': favorite.updatedAt.millisecondsSinceEpoch,
        'is_synced': 1,
        'is_deleted': favorite.isDeleted ? 1 : 0,
      };

  // ---------------------------------------------------------------------
  // Catatan
  // ---------------------------------------------------------------------

  /// Catatan milik [userId] (tanpa yang sudah dihapus), terbaru di depan.
  /// Bila [recipeId] diberikan, hanya catatan untuk resep itu.
  Future<List<RecipeNote>> getNotes(String userId, {String? recipeId}) async {
    final db = await _db;
    final rows = await db.query(
      notesTable,
      where: recipeId == null
          ? 'user_id = ? AND is_deleted = 0'
          : 'user_id = ? AND recipe_id = ? AND is_deleted = 0',
      whereArgs: recipeId == null ? [userId] : [userId, recipeId],
      orderBy: 'created_at DESC',
    );
    return _parseNotes(rows);
  }

  /// Menyimpan catatan baru.
  Future<void> insertNote(RecipeNote note) async {
    final db = await _db;
    await db.insert(
      notesTable,
      {
        'id': note.id,
        'user_id': note.userId,
        'recipe_id': note.recipeId,
        'recipe_name': note.recipeName,
        'content': note.content,
        'created_at': note.createdAt.millisecondsSinceEpoch,
        'updated_at': note.updatedAt.millisecondsSinceEpoch,
        'is_synced': 0,
        'is_deleted': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Mengubah isi catatan yang masih aktif milik [userId].
  Future<void> updateNoteContent(
    String userId,
    String noteId,
    String content,
  ) async {
    final db = await _db;
    await db.update(
      notesTable,
      {
        'content': content,
        'is_synced': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ? AND user_id = ? AND is_deleted = 0',
      whereArgs: [noteId, userId],
    );
  }

  /// Menandai catatan sebagai dihapus (baris dipertahankan untuk
  /// sinkronisasi).
  Future<void> markNoteDeleted(String userId, String noteId) async {
    final db = await _db;
    await db.update(
      notesTable,
      {
        'is_deleted': 1,
        'is_synced': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [noteId, userId],
    );
  }

  // ---------------------------------------------------------------------
  // Catatan: sinkronisasi
  // ---------------------------------------------------------------------

  /// Catatan yang belum dikirim ke cloud (termasuk yang sudah dihapus).
  Future<List<RecipeNote>> getPendingNotes(String userId) async {
    final db = await _db;
    final rows = await db.query(
      notesTable,
      where: 'user_id = ? AND is_synced = 0',
      whereArgs: [userId],
    );
    return _parseNotes(rows);
  }

  /// Menandai catatan sudah terkirim, hanya bila barisnya tidak berubah
  /// sejak dikirim (updated_at sama).
  Future<void> markNoteSynced(
    String userId,
    String noteId,
    int updatedAt,
  ) async {
    final db = await _db;
    await db.update(
      notesTable,
      {'is_synced': 1},
      where: 'id = ? AND user_id = ? AND updated_at = ?',
      whereArgs: [noteId, userId, updatedAt],
    );
  }

  /// Menerapkan dokumen catatan dari cloud dengan aturan last-write-wins.
  Future<RemoteApplyResult> applyRemoteNote(RecipeNote remote) async {
    final db = await _db;
    return db.transaction<RemoteApplyResult>((txn) async {
      final rows = await txn.query(
        notesTable,
        where: 'id = ? AND user_id = ?',
        whereArgs: [remote.id, remote.userId],
        limit: 1,
      );
      final remoteUpdated = remote.updatedAt.millisecondsSinceEpoch;

      if (rows.isEmpty) {
        if (remote.isDeleted) return RemoteApplyResult.ignored;
        await txn.insert(
          notesTable,
          _noteValues(remote),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return RemoteApplyResult.applied;
      }

      final localUpdated = rows.first['updated_at'] as int;
      final localSynced = (rows.first['is_synced'] as int? ?? 0) == 1;
      final where = 'id = ? AND user_id = ?';
      final whereArgs = [remote.id, remote.userId];

      if (remoteUpdated > localUpdated) {
        await txn.update(
          notesTable,
          _noteValues(remote),
          where: where,
          whereArgs: whereArgs,
        );
        return RemoteApplyResult.applied;
      }
      if (remoteUpdated == localUpdated) {
        if (!localSynced) {
          await txn.update(
            notesTable,
            {'is_synced': 1},
            where: where,
            whereArgs: whereArgs,
          );
        }
        return RemoteApplyResult.ignored;
      }

      if (localSynced) {
        await txn.update(
          notesTable,
          {'is_synced': 0},
          where: where,
          whereArgs: whereArgs,
        );
      }
      return RemoteApplyResult.localNewer;
    });
  }

  List<RecipeNote> _parseNotes(List<Map<String, Object?>> rows) {
    final notes = <RecipeNote>[];
    for (final row in rows) {
      try {
        notes.add(RecipeNote.fromMap(row));
      } on TypeError {
        continue;
      }
    }
    return notes;
  }

  Map<String, Object?> _noteValues(RecipeNote note) => {
        'id': note.id,
        'user_id': note.userId,
        'recipe_id': note.recipeId,
        'recipe_name': note.recipeName,
        'content': note.content,
        'created_at': note.createdAt.millisecondsSinceEpoch,
        'updated_at': note.updatedAt.millisecondsSinceEpoch,
        'is_synced': 1,
        'is_deleted': note.isDeleted ? 1 : 0,
      };

  // ---------------------------------------------------------------------
  // Sinkronisasi: ringkasan
  // ---------------------------------------------------------------------

  /// Jumlah perubahan milik [userId] yang belum dikirim ke cloud.
  Future<int> countPending(String userId) async {
    final db = await _db;
    final favorites = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM $favoritesTable '
        'WHERE user_id = ? AND is_synced = 0',
        [userId],
      ),
    );
    final notes = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM $notesTable WHERE user_id = ? AND is_synced = 0',
        [userId],
      ),
    );
    return (favorites ?? 0) + (notes ?? 0);
  }

  /// Menutup database (dipanggil saat aplikasi berakhir).
  Future<void> close() async {
    final opening = _opening;
    _opening = null;
    if (opening != null) {
      final db = await opening;
      await db.close();
    }
  }
}