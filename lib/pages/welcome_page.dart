import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../widgets/cooking_time_logo.dart';
import '../widgets/pill_button.dart';
import 'login_page.dart';
import 'register_page.dart';

/// Halaman sambutan untuk pengguna yang belum login.
///
/// Setelah [_autoNavigateDelay] tanpa interaksi, aplikasi otomatis membuka
/// halaman Masuk. Timer hanya berjalan satu kali sejak halaman ini dibuat,
/// dan dibatalkan begitu pengguna berpindah halaman.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  static const Duration _autoNavigateDelay = Duration(seconds: 10);

  Timer? _timer;

  // True hanya selama halaman tujuan sedang terbuka. Mencegah dua halaman
  // terbuka sekaligus (tap ganda atau timer yang bersamaan), tetapi kembali
  // false saat pengguna kembali ke Welcome sehingga tombol tetap berfungsi.
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_autoNavigateDelay, _onTimeout);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTimeout() {
    if (!mounted) return;
    // Jangan menumpuk halaman bila Welcome bukan halaman yang sedang tampil.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _open(const LoginPage());
  }

  Future<void> _open(Widget page) async {
    if (_isNavigating) return;
    _isNavigating = true;
    // Batalkan timer otomatis agar tidak terjadi perpindahan ganda.
    _timer?.cancel();

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );

    // Pengguna kembali ke Welcome: tombol boleh dipakai lagi.
    if (mounted) _isNavigating = false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.vanillaCream,
      // Dapat digulir pada layar pendek (mis. posisi mendatar) agar tidak
      // overflow; pada layar biasa tampilannya tetap sama.
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const Expanded(
                    child: Center(child: CookingTimeLogo(size: 96)),
                  ),
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.fromLTRB(24, 36, 24, 28 + bottomInset),
                    decoration: const BoxDecoration(
                      color: AppColors.mandarin,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(40),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selamat datang di CookingTime!',
                          style: textTheme.headlineSmall?.copyWith(
                            color: Colors.black,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Temukan resep lezat, jelajahi cita rasa baru, '
                          'dan jadikan setiap momen memasak lebih istimewa.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.black,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Row(
                          children: [
                            Expanded(
                              child: PillButton(
                                label: 'Masuk',
                                backgroundColor: AppColors.sengaSengana,
                                foregroundColor: Colors.white,
                                onPressed: () => _open(const LoginPage()),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: PillButton(
                                label: 'Daftar',
                                backgroundColor: AppColors.vanillaCream,
                                foregroundColor: AppColors.sengaSengana,
                                onPressed: () => _open(const RegisterPage()),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
