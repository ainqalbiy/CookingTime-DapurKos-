import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kerangka halaman Masuk dan Daftar, mengikuti desain referensi:
/// header Senga Sengana (panah kembali, link pindah halaman, judul,
/// subjudul), kartu putih melengkung yang menutupi sebagian header dan
/// memuat form, serta area bawah opsional ([footer]) berwarna Vanilla Cream.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
    required this.child,
    this.footer,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  /// Isi kartu putih (form).
  final Widget child;

  /// Isi area bawah (misalnya tombol login alternatif). Jika null, kartu
  /// putih memanjang sampai dasar layar.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final hasFooter = footer != null;

    return Scaffold(
      backgroundColor: AppColors.vanillaCream,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.sengaSengana,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back),
                                color: Colors.white,
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                              ),
                              TextButton(
                                onPressed: onAction,
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                child: Text(actionLabel),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                subtitle,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: Colors.white,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Kartu putih. Sudut atasnya yang melengkung memperlihatkan
                  // warna header di belakangnya.
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(36),
                      ),
                    ),
                    child: child,
                  ),
                ],
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Container(
              width: double.infinity,
              alignment: Alignment.topCenter,
              color: hasFooter ? AppColors.vanillaCream : Colors.white,
              padding: EdgeInsets.fromLTRB(
                24,
                hasFooter ? 24 : 0,
                24,
                24 + bottomInset,
              ),
              child: footer,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak pesan kesalahan yang dipakai pada form Masuk dan Daftar.
class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.sengaSengana,
            ),
      ),
    );
  }
}