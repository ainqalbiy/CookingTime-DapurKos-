import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../state/notification_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_format.dart';
import '../widgets/pill_button.dart';

/// Halaman Notifikasi: pemberitahuan keamanan akun dan resep terbaru yang
/// diterima perangkat. Kartu izin hanya muncul bila izin belum diberikan.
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
          if (provider.permission == NotificationPermission.denied) ...[
            _PermissionCard(onRequest: provider.requestPermission),
            const SizedBox(height: 16),
          ],
          if (history.isEmpty)
            Text(
              'Belum ada notifikasi. Info keamanan akun dan resep terbaru '
              'akan muncul di sini.',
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
  const _PermissionCard({required this.onRequest});

  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.notifications_off_outlined,
                color: AppColors.sengaSengana,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Notifikasi belum diizinkan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Jika dialog izin tidak muncul, aktifkan lewat Pengaturan HP '
            '→ Aplikasi → CookingTime → Notifikasi.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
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
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.notification});

  final AppNotification notification;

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
            child: const Icon(
              Icons.notifications,
              size: 20,
              color: AppColors.sengaSengana,
            ),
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
                  formatDateTime(notification.receivedAt),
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