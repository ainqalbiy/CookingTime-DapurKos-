/// Dari kondisi aplikasi mana sebuah notifikasi tercatat.
enum NotificationSource {
  /// Diterima saat aplikasi terbuka.
  foreground,

  /// Diketuk dari bilah notifikasi saat aplikasi di latar belakang.
  openedFromBackground,

  /// Diketuk dari bilah notifikasi saat aplikasi tertutup (terminated).
  openedFromTerminated,
}

/// Status izin notifikasi.
enum NotificationPermission { unknown, granted, denied }

/// Notifikasi yang diterima atau dibuka pengguna.
class AppNotification {
  const AppNotification({
    required this.title,
    required this.body,
    required this.source,
    required this.receivedAt,
  });

  final String title;
  final String body;
  final NotificationSource source;
  final DateTime receivedAt;

  /// Label kondisi untuk ditampilkan.
  String get sourceLabel => switch (source) {
        NotificationSource.foreground => 'Foreground',
        NotificationSource.openedFromBackground => 'Dibuka dari background',
        NotificationSource.openedFromTerminated => 'Dibuka dari terminated',
      };
}