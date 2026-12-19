import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Logo CookingTime: topi koki Senga Sengana dengan garis Mandarin,
/// diikuti wordmark dan tagline. Dipakai di Splash dan Welcome.
class CookingTimeLogo extends StatelessWidget {
  const CookingTimeLogo({super.key, this.size = 96});

  /// Lebar ikon topi koki. Ukuran teks mengikuti skala ini.
  final double size;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ChefHat(size: size),
        SizedBox(height: size * 0.18),
        Text.rich(
          TextSpan(
            style: textTheme.headlineMedium?.copyWith(
              fontSize: size * 0.4,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
            children: const [
              TextSpan(
                text: 'Cooking',
                style: TextStyle(color: AppColors.sengaSengana),
              ),
              TextSpan(
                text: 'Time',
                style: TextStyle(color: AppColors.mandarin),
              ),
            ],
          ),
        ),
        SizedBox(height: size * 0.06),
        Text(
          'RESEP HEMAT',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: size * 0.13,
            letterSpacing: size * 0.05,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ChefHat extends StatelessWidget {
  const _ChefHat({required this.size});

  final double size;

  Widget _puff(double diameter) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: const BoxDecoration(
        color: AppColors.sengaSengana,
        shape: BoxShape.circle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = size;

    return SizedBox(
      width: s,
      height: s * 0.9,
      child: Stack(
        children: [
          // Tiga gumpalan topi koki.
          Positioned(left: s * 0.08, top: s * 0.22, child: _puff(s * 0.40)),
          Positioned(left: s * 0.52, top: s * 0.22, child: _puff(s * 0.40)),
          Positioned(left: s * 0.24, top: 0, child: _puff(s * 0.52)),
          // Pita bagian bawah topi.
          Positioned(
            left: s * 0.2,
            top: s * 0.5,
            width: s * 0.6,
            height: s * 0.4,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.sengaSengana,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(s * 0.1),
                ),
              ),
            ),
          ),
          // Garis aksen Mandarin.
          Positioned(
            left: s * 0.2,
            top: s * 0.68,
            width: s * 0.6,
            height: s * 0.07,
            child: const ColoredBox(color: AppColors.mandarin),
          ),
        ],
      ),
    );
  }
}