import 'package:flutter/foundation.dart';

import '../models/recipe_feedback.dart';
import '../services/recipe_service.dart';

/// State pengiriman masukan. Halaman membaca [submission] dengan
/// FutureBuilder untuk menampilkan loading, error (termasuk timeout), dan
/// hasil sukses.
class FeedbackProvider extends ChangeNotifier {
  FeedbackProvider(this._service);

  final RecipeService _service;

  Future<FeedbackReceipt>? _submission;
  RecipeFeedback? _last;

  /// Pengiriman yang sedang atau sudah berjalan, atau null bila belum ada.
  Future<FeedbackReceipt>? get submission => _submission;

  /// Mengirim [feedback] ke server.
  void submit(RecipeFeedback feedback) {
    _last = feedback;
    final future = _service.submitFeedback(feedback);
    // Mencegah unhandled exception sebelum FutureBuilder mendengarkan.
    future.ignore();
    _submission = future;
    notifyListeners();
  }

  /// Mengulang pengiriman terakhir (tombol "Coba lagi").
  void retry() {
    final last = _last;
    if (last != null) submit(last);
  }

  /// Kembali ke form kosong.
  void reset() {
    if (_submission == null && _last == null) return;
    _submission = null;
    _last = null;
    notifyListeners();
  }
}