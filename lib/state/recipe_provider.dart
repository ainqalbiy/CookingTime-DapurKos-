import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../models/recipe_search_result.dart';
import '../services/recipe_service.dart';
import '../storage/database_helper.dart';
import '../storage/preferences_helper.dart';

/// State katalog resep, dibatasi pada [RecipeCategory.supportedNames].
///
/// Ada dua state filter yang terpisah:
/// - Home: [homeCategory] dan [homeFuture];
/// - Search: [searchQuery], [searchCategory], [searchFuture], dan
///   [searchHistory].
///
/// Hasil tiap kategori dan detail tiap resep disimpan di memori. Hasil
/// pencarian terakhir juga disimpan di SQLite dan dipakai saat offline.
class RecipeProvider extends ChangeNotifier {
  RecipeProvider(this._service, this._database, this._preferences) {
    _categoriesFuture = _track(_loadCategories());
    unawaited(_loadHistory());
  }

  /// Jumlah resep per kategori pada daftar "Semua".
  static const int _feedPerCategory = 8;

  final RecipeService _service;
  final DatabaseHelper _database;
  final PreferencesHelper _preferences;

  late Future<List<RecipeCategory>> _categoriesFuture;

  // Cache hasil filter per kategori (kunci: nama kategori API).
  final Map<String, Future<List<Recipe>>> _categoryFutures = {};

  // Cache detail lengkap per resep (kunci: id resep).
  final Map<String, Future<Recipe>> _detailFutures = {};

  // Gabungan lima kategori ("Semua").
  Future<List<Recipe>>? _feedFuture;

  // Permintaan daftar yang gagal, agar bisa diulang (lihat _dropFailedFeeds).
  final Set<String> _failedCategories = {};
  bool _feedFailed = false;

  // State Home.
  String? _homeCategory;

  // State Search (dimuat malas saat pertama dibaca).
  String _searchQuery = '';
  String? _searchCategory;
  Future<RecipeSearchResult>? _searchFuture;
  List<String> _searchHistory = const [];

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
  Future<List<Recipe>> get feedFuture => _feedFuture ??= _startFeed();

  Future<List<Recipe>> _startFeed() {
    final future = _track(_loadFeed());
    future.then<void>(
      (_) {},
      onError: (Object _) {
        _feedFailed = true;
      },
    );
    return future;
  }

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
    _feedFailed = false;
    _categoryFutures.clear();
    _failedCategories.clear();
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
  // Search
  // ---------------------------------------------------------------------

  /// Kata kunci pencarian saat ini (kosong jika tidak mencari).
  String get searchQuery => _searchQuery;

  /// Nama asli kategori terpilih di Search, atau null untuk "Semua".
  String? get searchCategory => _searchCategory;

  /// Riwayat pencarian, yang terbaru di depan.
  List<String> get searchHistory => _searchHistory;

  /// Hasil pencarian. Dimuat saat pertama kali dibaca. Bila permintaan ke
  /// server gagal, hasilnya diambil dari cache SQLite (jika ada).
  Future<RecipeSearchResult> get searchFuture =>
      _searchFuture ??= _track(_loadSearch());

  /// Mencari resep berdasarkan nama. Kata kunci kosong menampilkan daftar
  /// "Semua" (atau seluruh resep pada kategori terpilih).
  ///
  /// [saveToHistory] true menyimpan kata kunci ke riwayat (dipakai saat
  /// pengguna mengirim pencarian, bukan saat mengetik).
  void search(String query, {bool saveToHistory = false}) {
    final trimmed = query.trim();
    if (saveToHistory && trimmed.isNotEmpty) {
      unawaited(_recordHistory(trimmed));
    }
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

  /// Menghapus seluruh riwayat pencarian.
  Future<void> clearSearchHistory() async {
    _searchHistory = const [];
    notifyListeners();
    try {
      await _preferences.clearSearchHistory();
    } catch (e) {
      debugPrint('Gagal menghapus riwayat pencarian: $e');
    }
  }

  /// Membuang hasil gagal dari cache memori, supaya pemuatan berikutnya
  /// benar-benar meminta ulang ke server.
  void _dropFailedFeeds() {
    for (final category in _failedCategories) {
      _categoryFutures.remove(category);
    }
    _failedCategories.clear();
    if (_feedFailed) {
      _feedFuture = null;
      _feedFailed = false;
    }
  }

  void _refreshSearch() {
    _dropFailedFeeds();
    _searchFuture = _track(_loadSearch());
    notifyListeners();
  }

  Future<void> _loadHistory() async {
    try {
      _searchHistory = await _preferences.getSearchHistory();
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal membaca riwayat pencarian: $e');
    }
  }

  Future<void> _recordHistory(String query) async {
    try {
      _searchHistory = await _preferences.addSearchQuery(query);
      notifyListeners();
    } catch (e) {
      debugPrint('Gagal menyimpan riwayat pencarian: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Pemuatan data
  // ---------------------------------------------------------------------

  /// Resep satu kategori (hanya id, nama, gambar, dan kategori), disimpan
  /// per kategori.
  Future<List<Recipe>> _categoryFeed(String category) {
    return _categoryFutures.putIfAbsent(category, () {
      final future = _track(_service.filterByCategory(category));
      future.then<void>(
        (_) {},
        onError: (Object _) {
          _failedCategories.add(category);
        },
      );
      return future;
    });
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

  /// Memuat hasil pencarian dari server. Bila berhasil, hasil disimpan ke
  /// cache SQLite. Bila gagal, hasil pencarian terakhir dari cache dipakai
  /// (jika ada); jika cache kosong, kesalahan diteruskan ke tampilan.
  Future<RecipeSearchResult> _loadSearch() async {
    final query = _searchQuery;
    final category = _searchCategory;

    try {
      final recipes = await _fetchSearch(query, category);
      // Simpan hanya bila masih menjadi pencarian terbaru, supaya respons
      // lambat dari pencarian lama tidak menimpa hasil yang baru.
      if (query == _searchQuery && category == _searchCategory) {
        await _saveCache(recipes, query, category);
      }
      return RecipeSearchResult(
        recipes: recipes,
        query: query,
        category: category,
      );
    } on RecipeApiException {
      final cached = await _readCache();
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// Aturan pencarian:
  /// - ada kata kunci: cari per nama, buang kategori yang tidak didukung,
  ///   lalu saring per kategori terpilih (jika ada);
  /// - tanpa kata kunci tetapi ada kategori: resep kategori itu;
  /// - lainnya: gabungan lima kategori.
  Future<List<Recipe>> _fetchSearch(String query, String? category) async {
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

  Future<void> _saveCache(
    List<Recipe> recipes,
    String query,
    String? category,
  ) async {
    // Hasil kosong tidak menimpa cache yang masih berguna.
    if (recipes.isEmpty) return;
    try {
      await _database.replaceRecipeCache(
        recipes,
        query: query,
        category: category,
      );
    } catch (e) {
      debugPrint('Gagal menyimpan cache resep: $e');
    }
  }

  Future<RecipeSearchResult?> _readCache() async {
    try {
      return await _database.readRecipeCache();
    } catch (e) {
      debugPrint('Gagal membaca cache resep: $e');
      return null;
    }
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