import 'package:cached_network_image/cached_network_image.dart';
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

/// Kategori di Beranda: kapsul vertikal dengan gambar dalam lingkaran di
/// bagian atas dan nama di bawahnya. Kategori aktif berlatar Daisy Desi.
/// Bila [imageUrl] kosong atau gagal dimuat, [icon] yang ditampilkan.
class HomeCategoryItem extends StatelessWidget {
  const HomeCategoryItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.imageUrl = '',
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    // Kapsul ikut membesar bila ukuran huruf sistem diperbesar.
    final width = 72 * (textScaler.scale(12) / 12).clamp(1.0, 1.5);
    final height = 86 + textScaler.scale(30);
    final radius = BorderRadius.circular(width / 2);
    final fallback = Icon(icon, size: 28, color: AppColors.tropicana);

    return Semantics(
      button: true,
      selected: selected,
      child: SizedBox(
        width: width,
        height: height,
        child: Material(
          color: selected ? AppColors.daisyDesi : Colors.white,
          elevation: selected ? 5 : 2,
          shadowColor: Color(selected ? 0x66000000 : 0x33000000),
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          selected ? Colors.white : AppColors.vanillaCream,
                      shape: BoxShape.circle,
                    ),
                    child: imageUrl.isEmpty
                        ? fallback
                        : Padding(
                            padding: const EdgeInsets.all(6),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.contain,
                              errorWidget: (context, url, error) => fallback,
                            ),
                          ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.2,
                          color: AppColors.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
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
