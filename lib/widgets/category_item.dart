import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Ikon untuk kategori (berdasarkan nama asli dari API). Null atau
/// kategori tak dikenal memakai ikon "Semua".
IconData categoryIcon(String? apiName) {
  switch (apiName?.toLowerCase()) {
    case 'breakfast':
      return Icons.free_breakfast;
    case 'beef':
      return Icons.lunch_dining;
    case 'chicken':
      return Icons.dinner_dining;
    case 'dessert':
      return Icons.icecream;
    case 'vegan':
      return Icons.eco;
    default:
      return Icons.apps;
  }
}

/// Chip kategori berbentuk pil. Terpilih: Senga Sengana dengan teks putih.
class CategoryItem extends StatelessWidget {
  const CategoryItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.sengaSengana : Colors.white,
      elevation: selected ? 0 : 1,
      shadowColor: const Color(0x33000000),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.daisyDesi : AppColors.mandarin,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}