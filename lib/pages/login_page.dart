import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_provider.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/pill_button.dart';
import '../widgets/social_button.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final success = await auth.login(
      email: _emailController.text,
      password: _passwordController.text,
    );

    // AuthGate sudah menampilkan HomePage di bawah tumpukan halaman ini.
    // Tutup semua halaman di atasnya agar HomePage terlihat.
    if (success && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void _openRegister() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const RegisterPage()),
    );
  }

  Future<void> _forgotPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text,
      ),
    );
    if (email == null || !mounted) return;

    final error = await context.read<AuthProvider>().sendPasswordReset(email);
    if (!mounted) return;

    _showMessage(
      error ??
          'Tautan atur ulang kata sandi dikirim ke $email. '
              'Periksa kotak masuk atau folder spam.',
    );
  }

  void _showUnavailable(String provider) {
    _showMessage('Masuk dengan $provider belum tersedia.');
  }

  void _showMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((p) => p.isLoading);
    final errorMessage =
        context.select<AuthProvider, String?>((p) => p.errorMessage);

    return AuthScaffold(
      title: 'Masuk',
      subtitle: 'Selamat datang kembali! Masuk untuk menemukan resep '
          'favoritmu dan lanjutkan perjalanan memasakmu.',
      actionLabel: 'Daftar',
      onAction: isLoading ? null : _openRegister,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SocialButton(
            label: 'Lanjutkan dengan Google',
            brand: SocialBrand.google,
            onPressed: () => _showUnavailable('Google'),
          ),
          const SizedBox(height: 16),
          SocialButton(
            label: 'Lanjutkan dengan Facebook',
            brand: SocialBrand.facebook,
            onPressed: () => _showUnavailable('Facebook'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.email,
              enabled: !isLoading,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _passwordController,
              label: 'Kata sandi',
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: Validators.password,
              enabled: !isLoading,
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isLoading ? null : _forgotPassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  textStyle: const TextStyle(fontSize: 13),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Lupa kata sandi?'),
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 8),
              AuthErrorBox(message: errorMessage),
            ],
            const SizedBox(height: 20),
            PillButton(
              label: 'Masuk',
              backgroundColor: AppColors.sengaSengana,
              isLoading: isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog untuk memasukkan email yang akan dikirimi tautan atur ulang
/// kata sandi. Mengembalikan email (String) jika dikirim, atau null jika
/// dibatalkan. Controller dimiliki dan dibuang oleh dialog ini sendiri.
class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialEmail.trim());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lupa kata sandi'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan email akunmu. Kami akan mengirim tautan untuk '
              'mengatur ulang kata sandi.',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _controller,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: Validators.email,
              onSubmitted: (_) => _send(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _send,
          child: const Text('Kirim'),
        ),
      ],
    );
  }
}