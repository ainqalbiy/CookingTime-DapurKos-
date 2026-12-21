import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../state/notification_provider.dart';

/// Membungkus seluruh aplikasi dan menampilkan banner (SnackBar) saat
/// sebuah notifikasi diterima ketika aplikasi sedang terbuka (foreground).
class ForegroundNotificationBanner extends StatefulWidget {
  const ForegroundNotificationBanner({super.key, required this.child});

  final Widget child;

  @override
  State<ForegroundNotificationBanner> createState() =>
      _ForegroundNotificationBannerState();
}

class _ForegroundNotificationBannerState
    extends State<ForegroundNotificationBanner> {
  StreamSubscription<AppNotification>? _subscription;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscription ??=
        context.read<NotificationProvider>().foregroundMessages.listen(_show);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _show(AppNotification notification) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (notification.body.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(notification.body),
              ],
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}