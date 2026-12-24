import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/sync_manager.dart';
import '../state/sync_provider.dart';
import '../theme/app_colors.dart';
import '../utils/date_format.dart';

/// Baris status sinkronisasi cloud di halaman Profil. Diketuk untuk
/// menyinkronkan sekarang.
class SyncTile extends StatelessWidget {
  const SyncTile({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SyncProvider>();
    final state = provider.state;

    final IconData icon;
    final String subtitle;
    switch (state.status) {
      case SyncStatus.syncing:
        icon = Icons.sync;
        subtitle = 'Menyinkronkan...';
      case SyncStatus.offline:
        icon = Icons.cloud_off;
        subtitle = state.pending == 0
            ? 'Offline'
            : 'Offline: ${state.pending} perubahan menunggu';
      case SyncStatus.error:
        icon = Icons.sync_problem;
        subtitle = 'Gagal menyinkronkan. Ketuk untuk mencoba lagi.';
      case SyncStatus.idle:
        icon = Icons.cloud_done;
        final last = state.lastSyncedAt;
        subtitle = state.pending > 0
            ? '${state.pending} perubahan menunggu'
            : last == null
                ? 'Siap'
                : 'Tersinkron • ${formatDateTime(last)}';
    }

    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: state.status == SyncStatus.syncing ? null : provider.syncNow,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.tropicana.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.tropicana),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sinkronisasi cloud',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (state.status == SyncStatus.syncing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.mandarin,
                  ),
                )
              else
                const Icon(Icons.refresh, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}