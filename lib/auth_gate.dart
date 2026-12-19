import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'pages/main_shell.dart';
import 'pages/splash_page.dart';
import 'pages/welcome_page.dart';
import 'state/auth_provider.dart';

/// Penentu halaman awal.
///
/// Urutan: Splash (minimal 2,5 detik dan sampai Firebase selesai memeriksa
/// sesi) lalu MainShell jika sudah login, atau WelcomePage jika belum.
/// Sesi login tersimpan otomatis oleh Firebase.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const Duration _minSplash = Duration(milliseconds: 2500);

  Timer? _splashTimer;
  // State lokal untuk animasi splash (bukan state bersama aplikasi).
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(_minSplash, () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isInitialized =
        context.select<AuthProvider, bool>((p) => p.isInitialized);
    final isLoggedIn = context.select<AuthProvider, bool>((p) => p.isLoggedIn);

    final Widget current;
    if (!_splashDone || !isInitialized) {
      current = const SplashPage(key: ValueKey('splash'));
    } else if (isLoggedIn) {
      current = const MainShell(key: ValueKey('main'));
    } else {
      current = const WelcomePage(key: ValueKey('welcome'));
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: current,
    );
  }
}