import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/favorite.dart';
import '../models/recipe.dart';
import '../services/repository.dart';

/// State resep favorit milik pengguna yang sedang login.
///
/// Dihubungkan ke AuthProvider lewat ChangeNotifierProxyProvider yang
/// memanggil [updateUser] setiap kali akun berganti.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider(this._repository);

  final Repository _repository;

  StreamSubscription<List<Favorite>>? _subscription;
  String? _userId;
  List<Favorite> _favorites = const [];
  Set<String> _ids = const {};
  bool _isLoaded = false;
  bool _disposed = false;

  /// Favorit pengguna saat ini, yang terbaru di depan.
  List<Favorite> get favorites => _favorites;

  /// False sampai daftar favorit pertama selesai dibaca.
  bool get isLoaded => _isLoaded;

  bool isFavorite(String recipeId) => _ids.contains(recipeId);

  /// Resep lengkap yang tersimpan sebagai favorit, atau null bila resep
  /// bukan favorit atau datanya masih ringkasan.
  Recipe? detailedRecipe(String recipeId) {
    for (final favorite in _favorites) {
      if (favorite.recipeId == recipeId && favorite.recipe.hasDetails) {
        return favorite.recipe;
      }
    }
    return null;
  }

  /// Mengganti pengguna aktif. Dipanggil dari ProxyProvider (saat proses
  /// build), jadi tidak memanggil notifyListeners secara langsung. Tampilan
  /// diperbarui ketika data pengguna baru tiba dari database.
  void updateUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;

    unawaited(_subscription?.cancel());
    _subscription = null;
    _favorites = const [];
    _ids = const {};
    _isLoaded = false;

    if (userId == null) return;
    _subscription = _repository.watchFavorites(userId).listen(
      _onData,
      onError: (Object error) {
        debugPrint('Gagal membaca favorit: $error');
        _isLoaded = true;
        _notify();
      },
    );
  }

  void _onData(List<Favorite> favorites) {
    _favorites = favorites;
    _ids = {for (final favorite in favorites) favorite.recipeId};
    _isLoaded = true;
    _notify();
  }

  /// Menambah atau menghapus favorit. Mengembalikan true bila resep kini
  /// menjadi favorit, false bila dihapus, atau null bila belum ada
  /// pengguna yang masuk.
  Future<bool?> toggle(Recipe recipe) async {
    final userId = _userId;
    if (userId == null) return null;

    if (isFavorite(recipe.id)) {
      await _repository.removeFavorite(userId, recipe.id);
      return false;
    }
    await _repository.addFavorite(userId, recipe);
    return true;
  }

  Future<void> add(Recipe recipe) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.addFavorite(userId, recipe);
  }

  Future<void> remove(String recipeId) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.removeFavorite(userId, recipeId);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}