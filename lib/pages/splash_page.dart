import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../widgets/cooking_time_logo.dart';

/// Splash Screen: logo di tengah dengan lingkaran dekoratif besar di
/// sudut kanan atas dan kiri bawah. Tanpa teks tambahan.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.vanillaCream,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return Stack(
            children: [
              Positioned(
                top: -w * 0.36,
                right: -w * 0.36,
                child: _Circle(diameter: w * 0.72, color: AppColors.sengaSengana),
              ),
              Positioned(
                bottom: -w * 0.6,
                left: -w * 0.6,
                child: _Circle(diameter: w * 1.2, color: AppColors.mandarin),
              ),
              Center(
                child: CookingTimeLogo(size: math.min(w * 0.3, 130)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}