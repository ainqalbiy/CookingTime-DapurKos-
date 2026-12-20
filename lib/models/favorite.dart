import 'dart:convert';

import 'recipe.dart';

/// Resep favorit milik satu pengguna.
///
/// Menyimpan resep lengkap (bukan hanya id) agar daftar favorit bisa
/// ditampilkan tanpa internet.
class Favorite {
  const Favorite({
    required this.userId,
    required this.recipe,
    required this.savedAt,
    required this.updatedAt,
    this.isSynced = false,
  });

  /// UID pemilik (dari Firebase Authentication).
  final String userId;
  final Recipe recipe;

  /// Waktu resep disimpan sebagai favorit.
  final DateTime savedAt;

  /// Waktu perubahan terakhir (dipakai sinkronisasi).
  final DateTime updatedAt;

  /// True bila perubahan terakhir sudah dikirim ke cloud.
  final bool isSynced;

  String get recipeId => recipe.id;

  /// Identitas gabungan, unik per pengguna dan resep.
  String get id => '${userId}_${recipe.id}';

  /// Membaca satu baris tabel `favorites`.
  /// Melempar [FormatException] atau [TypeError] bila baris rusak.
  factory Favorite.fromMap(Map<String, Object?> row) {
    final decoded = jsonDecode(row['recipe_json'] as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('recipe_json bukan objek JSON.');
    }
    return Favorite(
      userId: row['user_id'] as String,
      recipe: Recipe.fromJson(decoded),
      savedAt: DateTime.fromMillisecondsSinceEpoch(row['saved_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      isSynced: (row['is_synced'] as int? ?? 0) == 1,
    );
  }
}