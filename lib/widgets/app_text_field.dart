import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Kolom input berbentuk pil berwarna Vanilla Cream dengan placeholder.
/// Dipakai oleh halaman Masuk dan Daftar serta dialog Lupa kata sandi.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.icon,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.isPassword = false,
    this.enabled = true,
    this.maxLength,
    this.onSubmitted,
  });

  final TextEditingController controller;

  /// Teks placeholder di dalam kolom.
  final String label;

  /// Ikon di kiri kolom (opsional).
  final IconData? icon;

  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool isPassword;
  final bool enabled;
  final int? maxLength;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  // State lokal widget (bukan state bersama), jadi memakai setState.
  bool _obscure = true;

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      maxLength: widget.maxLength,
      obscureText: widget.isPassword && _obscure,
      validator: widget.validator,
      style: const TextStyle(color: AppColors.textPrimary),
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        hintText: widget.label,
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 18,
        ),
        prefixIcon: widget.icon == null ? null : Icon(widget.icon),
        suffixIcon: widget.isPassword
            ? IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
        filled: true,
        fillColor: AppColors.vanillaCream,
        border: _border(Colors.transparent),
        enabledBorder: _border(Colors.transparent),
        disabledBorder: _border(Colors.transparent),
        focusedBorder: _border(AppColors.mandarin, width: 2),
        errorBorder: _border(AppColors.sengaSengana),
        focusedErrorBorder: _border(AppColors.sengaSengana, width: 2),
      ),
    );
  }
}