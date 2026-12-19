import 'package:material_ui/material_ui.dart';

import '../services/recipe_service.dart';
import '../theme/app_colors.dart';
import 'pill_button.dart';

/// Tampilan keadaan seragam untuk FutureBuilder: loading, kosong, dan error
/// (dengan tombol "Coba lagi" bila [onRetry] diberikan).
class StateView extends StatelessWidget {
  const StateView._({
    super.key,
    required this.message,
    this.icon,
    this.onRetry,
    this.isLoading = false,
  });

  const StateView.loading({Key? key, String message = 'Memuat...'})
      : this._(key: key, message: message, isLoading: true);

  const StateView.empty({
    Key? key,
    required String message,
    IconData icon = Icons.search_off,
  }) : this._(key: key, message: message, icon: icon);

  const StateView.error({
    Key? key,
    required String message,
    IconData icon = Icons.error_outline,
    VoidCallback? onRetry,
  }) : this._(key: key, message: message, icon: icon, onRetry: onRetry);

  /// Membuat tampilan error dengan pesan Indonesia sesuai jenis kesalahan.
  factory StateView.fromError(
    Object error, {
    Key? key,
    VoidCallback? onRetry,
  }) {
    if (error is RecipeApiException) {
      switch (error.kind) {
        case RecipeErrorKind.timeout:
          return StateView.error(
            key: key,
            icon: Icons.timer_off,
            message: 'Server terlalu lama merespons. Periksa koneksi '
                'internetmu lalu coba lagi.',
            onRetry: onRetry,
          );
        case RecipeErrorKind.network:
          return StateView.error(
            key: key,
            icon: Icons.wifi_off,
            message: 'Tidak ada koneksi internet. Periksa jaringanmu lalu '
                'coba lagi.',
            onRetry: onRetry,
          );
        case RecipeErrorKind.server:
          return StateView.error(
            key: key,
            icon: Icons.cloud_off,
            message: 'Server resep sedang bermasalah. Coba lagi beberapa '
                'saat.',
            onRetry: onRetry,
          );
        case RecipeErrorKind.parse:
          return StateView.error(
            key: key,
            message: 'Data resep tidak dapat dibaca. Coba lagi nanti.',
            onRetry: onRetry,
          );
      }
    }
    return StateView.error(
      key: key,
      message: 'Terjadi kesalahan. Silakan coba lagi.',
      onRetry: onRetry,
    );
  }

  final String message;
  final IconData? icon;
  final VoidCallback? onRetry;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading)
              const CircularProgressIndicator(color: AppColors.mandarin)
            else
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: AppColors.daisyDesi,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 44, color: AppColors.sengaSengana),
              ),
            const SizedBox(height: 20),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: PillButton(
                  label: 'Coba lagi',
                  icon: Icons.refresh,
                  backgroundColor: AppColors.sengaSengana,
                  onPressed: onRetry,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}