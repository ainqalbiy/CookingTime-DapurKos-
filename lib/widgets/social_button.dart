import 'package:material_ui/material_ui.dart';

enum SocialBrand { google, facebook }

/// Tombol pil putih dengan bayangan halus untuk login alternatif
/// (Google, Facebook): lencana merek di kiri, teks, dan panah di kanan.
class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.label,
    required this.brand,
    required this.onPressed,
  });

  final String label;
  final SocialBrand brand;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x33000000),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _BrandBadge(brand: brand),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 20, color: Colors.black),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lencana sederhana pengganti logo resmi (bisa diganti aset gambar nanti).
class _BrandBadge extends StatelessWidget {
  const _BrandBadge({required this.brand});

  final SocialBrand brand;

  @override
  Widget build(BuildContext context) {
    final isGoogle = brand == SocialBrand.google;

    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isGoogle ? Colors.white : const Color(0xFF1877F2),
        shape: BoxShape.circle,
      ),
      child: Text(
        isGoogle ? 'G' : 'f',
        style: TextStyle(
          color: isGoogle ? const Color(0xFF4285F4) : Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
    );
  }
}