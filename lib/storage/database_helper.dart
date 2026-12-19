import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/recipe.dart';
import '../models/recipe_search_result.dart';

/// Pengelola database SQLite lokal CookingTime.
///
/// Saat ini berisi satu tabel, `recipe_cache`, yang menyimpan hasil
/// pencarian terakhir agar bisa dibuka saat offline. Tabel favorit dan
/// catatan ditambahkan pada Tahap 6 dan 7 lewat migrasi versi.
///
/// Skema `recipe_cache`:
/// - id: id resep (kunci utama)
/// - position: urutan resep pada hasil pencarian
/// - json: data resep (format kunci TheMealDB)
/// - search_query: kata kunci pencarian yang menghasilkan data ini
/// - search_category: kategori terpilih saat pencarian (boleh kosong)
/// - cached_at: waktu penyimpanan (milidetik sejak epoch)
class DatabaseHelper {
  /// [databasePath] opsional, dipakai pengujian (mis. database di memori).
  /// Bila kosong, database disimpan di folder database bawaan aplikasi.
  DatabaseHelper({this.databasePath});

  static const String _fileName = 'cookingtime.db';
  static const int _version = 1;

  static const String recipeCacheTable = 'recipe_cache';

  final String? databasePath;
  Future<Database>? _opening;

  Future<Database> get _db => _opening ??= _open();

  Future<Database> _open() async {
    final path = databasePath ?? p.join(await getDatabasesPath(), _fileName);
    return openDatabase(path, version: _version, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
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