import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/favorite.dart';
import '../models/recipe_note.dart';

/// Akses Cloud Firestore untuk data pribadi pengguna.
///
/// Struktur data:
/// - `users/{uid}`: profil teknis (token FCM perangkat)
/// - `users/{uid}/favorites/{recipeId}`
/// - `users/{uid}/notes/{noteId}`
///
/// Security Rules membatasi akses hanya untuk pemilik UID.
class AppFirestoreService {
  AppFirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _user(String userId) =>
      _firestore.collection('users').doc(userId);

  CollectionReference<Map<String, dynamic>> _favorites(String userId) =>
      _user(userId).collection('favorites');

  CollectionReference<Map<String, dynamic>> _notes(String userId) =>
      _user(userId).collection('notes');

  /// Mengalirkan seluruh dokumen favorit [userId] secara realtime
  /// (termasuk yang bertanda hapus).
  Stream<List<Favorite>> watchFavorites(String userId) {
    return _favorites(userId).snapshots().map((snapshot) {
      final result = <Favorite>[];
      for (final doc in snapshot.docs) {
        try {
          result.add(Favorite.fromJson(userId, doc.data()));
        } on FormatException catch (e) {
          debugPrint('Dokumen favorit ${doc.id} dilewati: $e');
        } on TypeError catch (e) {
          debugPrint('Dokumen favorit ${doc.id} dilewati: $e');
        }
      }
      return result;
    });
  }

  /// Mengalirkan seluruh dokumen catatan [userId] secara realtime
  /// (termasuk yang bertanda hapus).
  Stream<List<RecipeNote>> watchNotes(String userId) {
    return _notes(userId).snapshots().map((snapshot) {
      final result = <RecipeNote>[];
      for (final doc in snapshot.docs) {
        try {
          result.add(RecipeNote.fromJson(userId, doc.data()));
        } on TypeError catch (e) {
          debugPrint('Dokumen catatan ${doc.id} dilewati: $e');
        }
      }
      return result;
    });
  }

  /// Menulis (membuat atau menimpa) dokumen favorit.
  Future<void> setFavorite(Favorite favorite) {
    return _favorites(favorite.userId)
        .doc(favorite.recipeId)
        .set(favorite.toJson());
  }

  /// Menulis (membuat atau menimpa) dokumen catatan.
  Future<void> setNote(RecipeNote note) {
    return _notes(note.userId).doc(note.id).set(note.toJson());
  }

  /// Menyimpan token FCM perangkat pada dokumen pengguna.
  Future<void> saveFcmToken(String userId, String token) {
    return _user(userId).set(
      {
        'fcmToken': token,
        'fcmTokenUpdatedAt': DateTime.now().millisecondsSinceEpoch,
        'platform': 'android',
      },
      SetOptions(merge: true),
    );
  }

  /// Menghapus token FCM dari dokumen pengguna (dipanggil sebelum keluar).
  Future<void> clearFcmToken(String userId) {
    return _user(userId).set(
      {'fcmToken': FieldValue.delete()},
      SetOptions(merge: true),
    );
  }
}