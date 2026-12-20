/// Catatan modifikasi pribadi milik satu pengguna untuk satu resep.
class RecipeNote {
  const RecipeNote({
    required this.id,
    required this.userId,
    required this.recipeId,
    required this.recipeName,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.isSynced = false,
  });

  /// Id unik (UUID). Dipakai juga sebagai id dokumen di cloud.
  final String id;

  /// UID pemilik (dari Firebase Authentication).
  final String userId;
  final String recipeId;

  /// Nama resep saat catatan dibuat (untuk ringkasan catatan).
  final String recipeName;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True bila perubahan terakhir sudah dikirim ke cloud.
  final bool isSynced;

  /// True bila catatan pernah diubah setelah dibuat.
  bool get wasEdited => updatedAt.difference(createdAt).inSeconds >= 1;

  /// Membaca satu baris tabel `notes`.
  /// Melempar [TypeError] bila baris rusak.
  factory RecipeNote.fromMap(Map<String, Object?> row) {
    return RecipeNote(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      recipeId: row['recipe_id'] as String,
      recipeName: row['recipe_name'] as String,
      content: row['content'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      isSynced: (row['is_synced'] as int? ?? 0) == 1,
    );
  }
}