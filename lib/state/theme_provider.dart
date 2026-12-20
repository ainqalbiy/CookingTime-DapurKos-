import 'package:material_ui/material_ui.dart';

import '../storage/preferences_helper.dart';

/// State mode tema (terang, gelap, atau ikut sistem). Pilihan disimpan di
/// SharedPreferences dan dibaca sebelum aplikasi tampil (lihat main.dart).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(
    this._preferences, {
    ThemeMode initialMode = ThemeMode.light,
  }) : _themeMode = initialMode;

  final PreferencesHelper _preferences;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Mengubah nama tersimpan menjadi [ThemeMode]. Nilai kosong atau tidak
  /// dikenal menjadi terang (bawaan identitas CookingTime).
  static ThemeMode modeFromName(String? name) {
    switch (name) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  /// Memilih mode tema dan menyimpannya.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      await _preferences.setThemeName(mode.name);
    } catch (e) {
      debugPrint('Gagal menyimpan preferensi tema: $e');
    }
  }
}