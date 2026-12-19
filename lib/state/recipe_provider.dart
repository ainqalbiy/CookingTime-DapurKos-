import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../services/recipe_service.dart';

/// State katalog resep, dibatasi pada [RecipeCategory.supportedNames].
///
/// Ada dua state filter yang terpisah:
/// - Home: [homeCategory] dan [homeFuture];
/// - Search: [searchQuery], [searchCategory], dan [searchFuture].
///
/// Hasil tiap kategori dan detail tiap resep disimpan (cache dalam memori),
/// sehingga setiap data hanya diminta sekali ke server.
class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._service) {
    _categoriesFuture = _track(_loadCategories());
  }

  /// Jumlah resep per kategori pada daftar "Semua".
  static const int _feedPerCategory = 8;

  final RecipeService _service;

  late Future<List<RecipeCategory>> _categoriesFuture;

  // Cache hasil filter per kategori (kunci: nama kategori API).
  final Map<String, Future<List<Recipe>>> _categoryFutures = {};

  // Cache detail lengkap per resep (kunci: id resep).
  final Map<String, Future<Recipe>> _detailFutures = {};

  // Gabungan lima kategori ("Semua").
  Future<List<Recipe>>? _feedFuture;

  // State Home.
  String? _homeCategory;

  // State Search (dimuat malas saat pertama dibaca).
  String _searchQuery = '';
  String? _searchCategory;
  Future<List<Recipe>>? _searchFuture;

  // ---------------------------------------------------------------------
  // Kategori
  // ---------------------------------------------------------------------

  Future<List<RecipeCategory>> get categoriesFuture => _categoriesFuture;

  /// Memuat ulang daftar kategori.
  void reloadCategories() {
    _categoriesFuture = _track(_loadCategories());
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Home
  // ---------------------------------------------------------------------

  /// Gabungan lima kategori, berselang-seling. Dipakai juga oleh banner.
  Future<List<Recipe>> get feedFuture => _feedFuture ??= _track(_loadFeed());

  /// Nama asli kategori terpilih di Home, atau null untuk "Semua".
  String? get homeCategory => _homeCategory;

  /// Daftar resep untuk Home sesuai [homeCategory].
  Future<List<Recipe>> get homeFuture {
    final category = _homeCategory;
    return category == null ? feedFuture : _categoryFeed(category);
  }

  /// Memilih kategori di Home. Null berarti "Semua".
  void selectHomeCategory(String? category) {
    if (category == _homeCategory) return;
    if (category != null && !RecipeCategory.isSupported(category)) return;
    _homeCategory = category;
    notifyListeners();
  }

  /// Memuat ulang data Home (tombol "Coba lagi"). Cache dikosongkan.
  void reloadHome() {
    _feedFuture = null;
    _categoryFutures.clear();
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Detail
  // ---------------------------------------------------------------------

  /// Resep lengkap (bahan dan langkah) untuk halaman Detail.
  ///
  /// Hanya dipakai untuk resep yang belum lengkap ([Recipe.hasDetails]
  /// bernilai false, misalnya kartu dari filter kategori). Hasilnya
  /// disimpan per id resep.
  Future<Recipe> detailFuture(Recipe recipe) {
    return _detailFutures.putIfAbsent(
      recipe.id,
      () => _track(_loadDetail(recipe)),
    );
  }

  /// Memuat ulang detail satu resep (tombol "Coba lagi").
  void reloadDetail(Recipe recipe) {
    _detailFutures.remove(recipe.id);
    notifyListeners();
  }

  Future<Recipe> _loadDetail(Recipe recipe) async {
    final full = await _service.lookup(recipe.id);
    if (full == null) {
      throw RecipeApiException(
        RecipeErrorKind.parse,
        'Resep ${recipe.id} tidak ditemukan.',
      );
    }
    return full;
  }

  // ---------------------------------------------------------------------
  // Search (dipakai halaman Cari pada Tahap 5B)
  // ---------------------------------------------------------------------

  /// Kata kunci pencarian saat ini (kosong jika tidak mencari).
  String get searchQuery => _searchQuery;

  /// Nama asli kategori terpilih di Search, atau null untuk "Semua".
  String? get searchCategory => _searchCategory;

  /// Hasil pencarian. Dimuat saat pertama kali dibaca.
  Future<List<Recipe>> get searchFuture =>
      _searchFuture ??= _track(_loadSearch());

  /// Mencari resep berdasarkan nama. Kata kunci kosong menampilkan daftar
  /// "Semua" (atau seluruh resep pada kategori terpilih).
  void search(String query) {
    final trimmed = query.trim();
    if (trimmed == _searchQuery) return;
    _searchQuery = trimmed;
    _refreshSearch();
  }

  /// Memilih kategori di Search. Null berarti "Semua".
  void selectSearchCategory(String? category) {
    if (category == _searchCategory) return;
    if (category != null && !RecipeCategory.isSupported(category)) return;
    _searchCategory = category;
    _refreshSearch();
  }

  /// Memuat ulang hasil pencarian.
  void reloadSearch() => _refreshSearch();

  void _refreshSearch() {
    _searchFuture = _track(_loadSearch());
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Pemuatan data
  // ---------------------------------------------------------------------

  /// Resep satu kategori (hanya id, nama, gambar, dan kategori), disimpan
  /// per kategori.
  Future<List<Recipe>> _categoryFeed(String category) {
    return _categoryFutures.putIfAbsent(
      category,
      () => _track(_service.filterByCategory(category)),
    );
  }

  /// Mengambil kelima kategori (memakai cache), lalu menyusunnya
  /// berselang-seling agar daftar bervariasi.
  Future<List<Recipe>> _loadFeed() async {
    final groups = await Future.wait(
      RecipeCategory.supportedNames.map(_categoryFeed),
    );

    final feed = <Recipe>[];
    for (var i = 0; i < _feedPerCategory; i++) {
      for (final group in groups) {
        if (i < group.length) feed.add(group[i]);
      }
    }
    return feed;
  }

  /// Aturan pencarian:
  /// - ada kata kunci: cari per nama, buang kategori yang tidak didukung,
  ///   lalu saring per kategori terpilih (jika ada);
  /// - tanpa kata kunci tetapi ada kategori: resep kategori itu;
  /// - lainnya: gabungan lima kategori.
  Future<List<Recipe>> _loadSearch() async {
    final query = _searchQuery;
    final category = _searchCategory;

    if (query.isNotEmpty) {
      final results = await _service.searchByName(query);
      return results.where((r) {
        if (!RecipeCategory.isSupported(r.category)) return false;
        if (category == null) return true;
        return r.category.toLowerCase() == category.toLowerCase();
      }).toList();
    }
    if (category != null) return _categoryFeed(category);
    return feedFuture;
  }

  /// Mengambil kategori dari API, menyisakan yang didukung dengan urutan
  /// tetap.
  Future<List<RecipeCategory>> _loadCategories() async {
    final all = await _service.fetchCategories();
    final supported =
        all.where((c) => RecipeCategory.isSupported(c.name)).toList();
    supported.sort(
      (a, b) => RecipeCategory.orderOf(a.name)
          .compareTo(RecipeCategory.orderOf(b.name)),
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