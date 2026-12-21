import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../state/notification_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_format.dart';
import '../widgets/pill_button.dart';

/// Halaman Notifikasi: status izin, token FCM (untuk pengujian lewat
/// Firebase Console), dan riwayat notifikasi beserta kondisi aplikasi saat
/// notifikasi diterima atau dibuka.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final history = provider.history;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _PermissionCard(
            permission: provider.permission,
            onRequest: provider.requestPermission,
          ),
          const SizedBox(height: 16),
          _TokenCard(token: provider.token),
          const SizedBox(height: 24),
          Text(
            'Riwayat notifikasi',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            Text(
              'Belum ada notifikasi. Kirim pesan uji dari Firebase Console '
              'ke token di atas.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            )
          else
            for (final item in history) ...[
              _HistoryTile(notification: item),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.permission, required this.onRequest});

  final NotificationPermission permission;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final granted = permission == NotificationPermission.granted;
    final denied = permission == NotificationPermission.denied;
    final textTheme = Theme.of(context).textTheme;

    final String title;
    switch (permission) {
      case NotificationPermission.granted:
        title = 'Notifikasi diizinkan';
      case NotificationPermission.denied:
        title = 'Notifikasi belum diizinkan';
      case NotificationPermission.unknown:
        title = 'Memeriksa izin notifikasi...';
    }

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                granted
                    ? Icons.notifications_active
                    : Icons.notifications_off_outlined,
                color: granted ? AppColors.tropicana : AppColors.sengaSengana,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (denied) ...[
            const SizedBox(height: 8),
            Text(
              'Jika dialog izin tidak muncul, aktifkan lewat Pengaturan HP '
              '→ Aplikasi → CookingTime → Notifikasi.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            PillButton(
              label: 'Aktifkan notifikasi',
              icon: Icons.notifications,
              backgroundColor: AppColors.sengaSengana,
              onPressed: onRequest,
            ),
          ],
        ],
      ),
    );
  }
}

class _TokenCard extends StatelessWidget {
  const _TokenCard({required this.token});

  final String? token;

  Future<void> _copy(BuildContext context, String value) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: value));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Token disalin')));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final value = token;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Token FCM perangkat',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (value == null)
            Text(
              'Token belum tersedia. Pastikan perangkat online dan memakai '
              'Google Play Services.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            )
          else ...[
            SelectableText(
              value,
              style: textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontSize: 11,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _copy(context, value),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Salin token'),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tempel token ini di Firebase Console → Messaging → Kirim '
              'pesan uji.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.notification});

  final AppNotification notification;

  IconData get _icon => switch (notification.source) {
        NotificationSource.foreground => Icons.visibility,
        NotificationSource.openedFromBackground => Icons.notifications_active,
        NotificationSource.openedFromTerminated => Icons.power_settings_new,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return _Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.daisyDesi,
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, size: 20, color: AppColors.sengaSengana),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (notification.body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: textTheme.bodySmall?.copyWith(height: 1.4),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  '${notification.sourceLabel} • '
                  '${formatDateTime(notification.receivedAt)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.mandarin,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}