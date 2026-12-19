import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../services/recipe_service.dart';

/// State katalog resep: daftar resep, kategori, kata kunci pencarian, dan
/// kategori terpilih. Halaman membaca [recipesFuture] dan
/// [categoriesFuture] dengan FutureBuilder.
///
/// Seluruh data dibatasi pada [RecipeCategory.supportedNames].
class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._service) {
    _recipesFuture = _track(_loadRecipes());
    _categoriesFuture = _track(_loadCategories());
  }

  /// Jumlah resep per kategori pada daftar "Semua".
  static const int _feedPerCategory = 8;

  final RecipeService _service;

  late Future<List<Recipe>> _recipesFuture;
  late Future<List<RecipeCategory>> _categoriesFuture;

  String _query = '';
  String? _selectedCategory;

  Future<List<Recipe>> get recipesFuture => _recipesFuture;
  Future<List<RecipeCategory>> get categoriesFuture => _categoriesFuture;

  /// Kata kunci pencarian saat ini (kosong jika tidak mencari).
  String get query => _query;

  /// Nama asli kategori terpilih, atau null untuk "Semua".
  String? get selectedCategory => _selectedCategory;

  /// Mencari resep berdasarkan nama. Kata kunci kosong menampilkan daftar
  /// "Semua" (atau seluruh resep pada kategori terpilih).
  void search(String query) {
    final trimmed = query.trim();
    if (trimmed == _query) return;
    _query = trimmed;
    _refreshRecipes();
  }

  /// Memilih kategori. Null berarti "Semua". Kategori di luar yang
  /// didukung diabaikan.
  void selectCategory(String? category) {
    if (category == _selectedCategory) return;
    if (category != null && !RecipeCategory.isSupported(category)) return;
    _selectedCategory = category;
    _refreshRecipes();
  }

  /// Memuat ulang daftar resep (dipakai tombol "Coba lagi").
  void reload() => _refreshRecipes();

  /// Memuat ulang daftar kategori.
  void reloadCategories() {
    _categoriesFuture = _track(_loadCategories());
    notifyListeners();
  }

  void _refreshRecipes() {
    _recipesFuture = _track(_loadRecipes());
    notifyListeners();
  }

  /// Aturan pemuatan:
  /// - ada kata kunci: cari per nama, buang kategori yang tidak didukung,
  ///   lalu saring per kategori terpilih (jika ada);
  /// - tanpa kata kunci tetapi ada kategori: ambil resep kategori itu;
  /// - lainnya: gabungan kelima kategori.
  Future<List<Recipe>> _loadRecipes() async {
    final query = _query;
    final category = _selectedCategory;

    if (query.isNotEmpty) {
      final results = await _service.searchByName(query);
      return results.where((r) {
        if (!RecipeCategory.isSupported(r.category)) return false;
        if (category == null) return true;
        return r.category.toLowerCase() == category.toLowerCase();
      }).toList();
    }
    if (category != null) {
      return _service.filterByCategory(category);
    }
    return _loadDefaultFeed();
  }

  /// Mengambil kelima kategori sekaligus, lalu menyusunnya berselang-seling
  /// (satu resep dari tiap kategori, berulang) agar daftar bervariasi.
  Future<List<Recipe>> _loadDefaultFeed() async {
    final groups = await Future.wait(
      RecipeCategory.supportedNames.map(_service.filterByCategory),
    );

    final feed = <Recipe>[];
    for (var i = 0; i < _feedPerCategory; i++) {
      for (final group in groups) {
        if (i < group.length) feed.add(group[i]);
      }
    }
    return feed;
  }

  /// Mengambil kategori dari API, menyisakan yang didukung dengan urutan
  /// tetap.
  Future<List<RecipeCategory>> _loadCategories() async {
    final all = await _service.fetchCategories();
    final supported =
        all.where((c) => RecipeCategory.isSupported(c.name)).toList();
    supported.sort(
      (a, b) =>
          RecipeCategory.orderOf(a.name).compareTo(RecipeCategory.orderOf(b.name)),
    );
    return supported;
  }

  /// Menandai error Future sebagai "sudah ditangani" agar tidak muncul
  /// sebagai unhandled exception sebelum FutureBuilder mendengarkannya.
  /// FutureBuilder tetap menerima error tersebut.
  Future<T> _track<T>(Future<T> future) {
    future.ignore();
    return future;
  }
}