import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengelola preferensi sederhana (SharedPreferences).
///
/// Menyimpan dua preferensi: riwayat pencarian dan mode tema.
class PreferencesHelper {
  PreferencesHelper({SharedPreferencesAsync? preferences})
      : _prefs = preferences ?? SharedPreferencesAsync();

  static const String _searchHistoryKey = 'search_history';
  static const String _themeKey = 'theme_mode';

  /// Jumlah maksimal riwayat pencarian yang disimpan.
  static const int maxSearchHistory = 8;

  final SharedPreferencesAsync _prefs;

  // ---------------------------------------------------------------------
  // Riwayat pencarian
  // ---------------------------------------------------------------------

  /// Riwayat pencarian, yang terbaru di depan.
  Future<List<String>> getSearchHistory() async {
    final stored = await _prefs.getStringList(_searchHistoryKey);
    return stored ?? <String>[];
  }

  /// Menambahkan [query] ke riwayat: ditaruh paling depan, tanpa duplikat
  /// (huruf besar/kecil dianggap sama), dan dibatasi [maxSearchHistory].
  /// Mengembalikan riwayat terbaru.
  Future<List<String>> addSearchQuery(String query) async {
    final trimmed = query.trim();
    final history = await getSearchHistory();
    if (trimmed.isEmpty) return history;

    final updated = <String>[
      trimmed,
      ...history.where((q) => q.toLowerCase() != trimmed.toLowerCase()),
    ].take(maxSearchHistory).toList();

    await _prefs.setStringList(_searchHistoryKey, updated);
    return updated;
  }

  Future<void> clearSearchHistory() => _prefs.remove(_searchHistoryKey);

  // ---------------------------------------------------------------------
  // Tema
  // ---------------------------------------------------------------------

  /// Nama mode tema yang tersimpan ('light', 'dark', atau 'system'),
  /// atau null bila belum pernah dipilih atau gagal dibaca.
  Future<String?> getThemeName() async {
    try {
      return await _prefs.getString(_themeKey);
    } catch (e) {
      debugPrint('Gagal membaca preferensi tema: $e');
      return null;
    }
  }

  Future<void> setThemeName(String name) => _prefs.setString(_themeKey, name);
}