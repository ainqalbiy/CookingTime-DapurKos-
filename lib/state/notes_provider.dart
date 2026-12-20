import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/recipe.dart';
import '../models/recipe_note.dart';
import '../services/repository.dart';

/// State catatan modifikasi milik pengguna yang sedang login.
///
/// Dihubungkan ke AuthProvider lewat ChangeNotifierProxyProvider yang
/// memanggil [updateUser] setiap kali akun berganti.
class NotesProvider extends ChangeNotifier {
  NotesProvider(this._repository);

  final Repository _repository;

  StreamSubscription<List<RecipeNote>>? _subscription;
  String? _userId;
  List<RecipeNote> _notes = const [];
  Map<String, List<RecipeNote>> _byRecipe = const {};
  bool _isLoaded = false;
  bool _disposed = false;

  /// Seluruh catatan pengguna saat ini, yang terbaru di depan.
  List<RecipeNote> get notes => _notes;

  /// False sampai daftar catatan pertama selesai dibaca.
  bool get isLoaded => _isLoaded;

  /// Catatan untuk satu resep, yang terbaru di depan.
  List<RecipeNote> notesFor(String recipeId) =>
      _byRecipe[recipeId] ?? const <RecipeNote>[];

  int countFor(String recipeId) => notesFor(recipeId).length;

  /// Mengganti pengguna aktif. Dipanggil dari ProxyProvider (saat proses
  /// build), jadi tidak memanggil notifyListeners secara langsung.
  void updateUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;

    unawaited(_subscription?.cancel());
    _subscription = null;
    _notes = const [];
    _byRecipe = const {};
    _isLoaded = false;

    if (userId == null) return;
    _subscription = _repository.watchNotes(userId).listen(
      _onData,
      onError: (Object error) {
        debugPrint('Gagal membaca catatan: $error');
        _isLoaded = true;
        _notify();
      },
    );
  }

  void _onData(List<RecipeNote> notes) {
    final grouped = <String, List<RecipeNote>>{};
    for (final note in notes) {
      grouped.putIfAbsent(note.recipeId, () => <RecipeNote>[]).add(note);
    }
    _notes = notes;
    _byRecipe = {
      for (final entry in grouped.entries)
        entry.key: List<RecipeNote>.unmodifiable(entry.value),
    };
    _isLoaded = true;
    _notify();
  }

  /// Aliran catatan satu resep untuk StreamBuilder. Dibuat sekali oleh
  /// halaman yang memakainya (bukan di setiap build).
  Stream<List<RecipeNote>> watchNotesFor(String recipeId) {
    final userId = _userId;
    if (userId == null) return Stream.value(const <RecipeNote>[]);
    return _repository.watchNotes(userId, recipeId: recipeId);
  }

  Future<void> addNote(Recipe recipe, String content) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.addNote(userId, recipe, content);
  }

  Future<void> updateNote(RecipeNote note, String content) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.updateNote(userId, note.id, content);
  }

  Future<void> deleteNote(RecipeNote note) async {
    final userId = _userId;
    if (userId == null) return;
    await _repository.deleteNote(userId, note.id);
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