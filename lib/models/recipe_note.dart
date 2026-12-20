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
    this.isDeleted = false,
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

  /// True bila sudah dihapus pengguna (penanda untuk sinkronisasi).
  final bool isDeleted;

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
      isDeleted: (row['is_deleted'] as int? ?? 0) == 1,
    );
  }

  /// Dokumen Firestore: `users/{uid}/notes/{id}`.
  Map<String, dynamic> toJson() => {
        'id': id,
        'recipeId': recipeId,
        'recipeName': recipeName,
        'content': content,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'deleted': isDeleted,
      };

  /// Membaca dokumen Firestore milik [userId].
  /// Melempar [TypeError] bila dokumen rusak.
  factory RecipeNote.fromJson(String userId, Map<String, dynamic> json) {
    return RecipeNote(
      id: json['id'] as String,
      userId: userId,
      recipeId: json['recipeId'] as String,
      recipeName: json['recipeName'] as String,
      content: json['content'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as num).toInt(),
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['updatedAt'] as num).toInt(),
      ),
      isSynced: true,
      isDeleted: json['deleted'] == true,
    );
  }
}