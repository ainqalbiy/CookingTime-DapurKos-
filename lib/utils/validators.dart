/// Fungsi validasi input form. Mengembalikan null jika input valid,
/// atau pesan kesalahan (String) jika tidak valid.
class Validators {
  Validators._();

  /// Panjang maksimal catatan modifikasi.
  static const int maxNoteLength = 1000;

  /// Batas panjang pesan masukan.
  static const int minFeedbackLength = 10;
  static const int maxFeedbackLength = 500;

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama tidak boleh kosong';
    if (text.length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email tidak boleh kosong';
    if (!_emailRegex.hasMatch(text)) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Kata sandi tidak boleh kosong';
    if (text.length < 6) return 'Kata sandi minimal 6 karakter';
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final text = value ?? '';
    if (text.isEmpty) return 'Konfirmasi kata sandi tidak boleh kosong';
    if (text != original) return 'Konfirmasi kata sandi tidak sama';
    return null;
  }

  static String? note(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Catatan tidak boleh kosong';
    if (text.length > maxNoteLength) {
      return 'Catatan maksimal $maxNoteLength karakter';
    }
    return null;
  }

  static String? feedbackMessage(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Masukan tidak boleh kosong';
    if (text.length < minFeedbackLength) {
      return 'Masukan minimal $minFeedbackLength karakter';
    }
    if (text.length > maxFeedbackLength) {
      return 'Masukan maksimal $maxFeedbackLength karakter';
    }
    return null;
  }
}