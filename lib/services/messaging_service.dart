import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/app_notification.dart';

/// Penangan pesan saat aplikasi di latar belakang atau tertutup.
///
/// Harus berupa fungsi top-level karena dijalankan di isolate terpisah.
/// Untuk pesan berjenis "notification", sistem Android menampilkan
/// notifikasi sendiri; fungsi ini hanya mencatat ke log.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint(
    'FCM latar belakang: ${message.messageId} | ${message.notification?.title}',
  );
}

/// Pembungkus Firebase Cloud Messaging.
///
/// Catatan: Firebase sedang beralih dari token pendaftaran FCM ke
/// Firebase Installation ID (FID). API token (`getToken`, `onTokenRefresh`)
/// ditandai deprecated tetapi masih berfungsi selama FID belum diaktifkan
/// lewat AndroidManifest. Proyek ini sengaja tetap memakai token karena
/// pengujian lewat Firebase Console ("Send test message") memakainya.
/// Untuk beralih ke FID: aktifkan
/// `firebase_messaging_installation_id_enabled` di manifest, ganti
/// `getToken()` dengan `register()` dan `onTokenRefresh` dengan
/// `onRegistered`.
class AppMessagingService {
  AppMessagingService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  bool _isGranted(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  /// Apakah izin notifikasi sudah diberikan.
  Future<bool> isPermissionGranted() async {
    final settings = await _messaging.getNotificationSettings();
    return _isGranted(settings.authorizationStatus);
  }

  /// Meminta izin notifikasi (Android 13+ menampilkan dialog sistem).
  /// Mengembalikan true bila diizinkan.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return _isGranted(settings.authorizationStatus);
  }

  /// Token pendaftaran perangkat ini.
  // ignore: deprecated_member_use
  Future<String?> getToken() => _messaging.getToken();

  /// Token baru saat Firebase memperbaruinya.
  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// Pesan yang diterima saat aplikasi terbuka.
  Stream<AppNotification> get onForegroundMessage {
    return FirebaseMessaging.onMessage.map(
      (message) => _convert(message, NotificationSource.foreground),
    );
  }

  /// Notifikasi yang diketuk saat aplikasi di latar belakang.
  Stream<AppNotification> get onOpenedFromBackground {
    return FirebaseMessaging.onMessageOpenedApp.map(
      (message) => _convert(message, NotificationSource.openedFromBackground),
    );
  }

  /// Notifikasi yang diketuk hingga membuka aplikasi dari kondisi tertutup,
  /// atau null bila aplikasi tidak dibuka lewat notifikasi.
  Future<AppNotification?> getInitialNotification() async {
    final message = await _messaging.getInitialMessage();
    if (message == null) return null;
    return _convert(message, NotificationSource.openedFromTerminated);
  }

  AppNotification _convert(RemoteMessage message, NotificationSource source) {
    final notification = message.notification;
    return AppNotification(
      title: notification?.title ??
          message.data['title']?.toString() ??
          'Notifikasi',
      body: notification?.body ?? message.data['body']?.toString() ?? '',
      source: source,
      receivedAt: DateTime.now(),
    );
  }
}