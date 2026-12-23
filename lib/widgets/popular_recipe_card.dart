import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../state/favorite_provider.dart';
import '../theme/app_colors.dart';
import 'favorite_widgets.dart';
import 'recipe_card.dart';

/// Kartu "Resep Pilihan" di Beranda.
///
/// Bentuknya: foto bulat besar yang menonjol di atas badan kartu Daisy Desi
/// bersudut sangat bulat, tombol favorit bulat di sudut kanan atas, lalu
/// nama, kategori, dan tombol putih selebar kartu.
class PopularRecipeCard extends StatelessWidget {
  const PopularRecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
  });

  final Recipe recipe;
  final VoidCallback onTap;

  /// Lebar kartu: sedikit lebih dari setengah layar, sehingga kartu kedua
  /// terlihat di sampingnya.
  static double widthFor(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.54).clamp(180.0, 230.0);

  /// Tinggi kartu (termasuk foto yang menonjol). Bertambah bila ukuran
  /// huruf sistem diperbesar.
  static double heightFor(BuildContext context) {
    final extra = MediaQuery.textScalerOf(context).scale(70) - 70;
    final width = widthFor(context);
    // Rasio sekitar 3:4, dengan batas minimum agar teks selalu muat di
    // bawah foto pada layar sempit.
    final ratio = width * 1.38;
    final minimum = width * 0.74 + 128;
    return (ratio > minimum ? ratio : minimum) + (extra > 0 ? extra : 0);
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<FavoriteProvider, bool>(
      (p) => p.isFavorite(recipe.id),
    );

    final width = widthFor(context);
    final photo = width * 0.74; // diameter foto
    final overhang = photo * 0.28; // bagian foto di atas badan kartu
    const radius = BorderRadius.all(Radius.circular(40));

    return SizedBox(
      width: width,
      height: heightFor(context),
      child: Stack(
        children: [
          // Badan kartu.
          Positioned(
            top: overhang,
            left: 0,
            right: 0,
            bottom: 0,
            child: Material(
              color: AppColors.daisyDesi,
              elevation: 4,
              shadowColor: const Color(0x40000000),
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    photo - overhang + 8,
                    14,
                    12,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        recipe.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (recipe.category.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.restaurant_menu,
                              size: 13,
                              color: AppColors.sengaSengana,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                RecipeCategory.labelFor(recipe.category),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Text(
                          'Lihat Resep',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Foto bulat yang menonjol keluar dari bagian atas kartu.
          Positioned(
            top: 0,
            left: (width - photo) / 2,
            width: photo,
            height: photo,
            child: GestureDetector(
              onTap: onTap,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x4D000000),
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: RecipeImage(
                    url: recipe.thumbnail,
                    width: photo,
                    height: photo,
                  ),
                ),
              ),
            ),
          ),
          // Lencana favorit di sudut kanan atas.
          Positioned(
            top: overhang - 20,
            right: 0,
            child: Material(
              color: AppColors.sengaSengana,
              elevation: 3,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => toggleFavoriteWithFeedback(context, recipe),
                child: SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
