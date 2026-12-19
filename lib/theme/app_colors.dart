import 'package:material_ui/material_ui.dart';

/// Palet warna DapurKos, mengikuti gambar referensi pertama pada
/// dokumen rancangan.
class AppColors {
  AppColors._();

  // Palet utama
  static const Color sengaSengana = Color(0xFFB30008); // identitas, logo, penekanan
  static const Color mandarin = Color(0xFFF57D44); // header, tombol utama, aksen
  static const Color daisyDesi = Color(0xFFFFE08E); // highlight
  static const Color vanillaCream = Color(0xFFFFF8E0); // latar utama
  static const Color kiwiColada = Color(0xFFC1D653); // kategori, elemen pendukung
  static const Color tropicana = Color(0xFF769F13); // aksen hijau, status

  // Mode terang
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF3B2A25);
  static const Color textSecondary = Color(0xFF7A6A63);

  // Mode gelap
  static const Color darkBackground = Color(0xFF1F1613);
  static const Color darkSurface = Color(0xFF2C201C);
  static const Color darkTextPrimary = Color(0xFFFFF3E3);
  static const Color darkTextSecondary = Color(0xFFC9B8AE);
  static const Color darkError = Color(0xFFFF8A80);
}