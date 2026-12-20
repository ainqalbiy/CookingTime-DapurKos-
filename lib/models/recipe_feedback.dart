/// Masukan pengguna yang dikirim lewat request POST.
class RecipeFeedback {
  const RecipeFeedback({
    required this.message,
    required this.rating,
    this.recipeName = '',
  });

  /// Isi masukan.
  final String message;

  /// Penilaian 1 sampai 5.
  final int rating;

  /// Nama resep yang dimaksud (opsional).
  final String recipeName;

  /// Badan permintaan. Kunci `title`, `body`, dan `userId` mengikuti format
  /// API simulasi; `userId` adalah angka tetap agar pengenal akun yang
  /// sebenarnya tidak dikirim ke layanan publik.
  Map<String, dynamic> toJson() => {
        'title': recipeName.isEmpty
            ? 'Masukan CookingTime'
            : 'Masukan resep: $recipeName',
        'body': message,
        'rating': rating,
        'userId': 1,
      };
}

/// Tanda terima dari server setelah masukan diterima.
class FeedbackReceipt {
  const FeedbackReceipt({required this.id});

  final String id;

  factory FeedbackReceipt.fromJson(Map<String, dynamic> json) {
    return FeedbackReceipt(id: (json['id'] ?? '').toString());
  }
}