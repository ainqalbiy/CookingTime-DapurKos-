import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../theme/app_colors.dart';

/// Gambar resep dari jaringan dengan cache. Menampilkan latar Daisy Desi
/// saat memuat dan ikon restoran bila URL kosong atau gagal dimuat.
class RecipeImage extends StatelessWidget {
  const RecipeImage({super.key, required this.url, this.width, this.height});

  final String url;
  final double? width;
  final double? height;

  Widget _fallback() {
    return const ColoredBox(
      color: AppColors.daisyDesi,
      child: Center(
        child: Icon(Icons.restaurant, color: AppColors.mandarin),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = url.isEmpty
        ? _fallback()
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            width: width,
            height: height,
            placeholder: (context, url) =>
                const ColoredBox(color: AppColors.daisyDesi),
            errorWidget: (context, url, error) => _fallback(),
          );

    return SizedBox(width: width, height: height, child: child);
  }
}

/// Kartu resep bergambar: foto, label kategori, dan nama resep.
///
/// [onTap] (membuka detail) dan [onFavoriteTap] (tombol hati) opsional.
/// Tombol hati hanya tampil bila [onFavoriteTap] diberikan. Tinggi kartu
/// ditentukan oleh induknya.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    this.width,
    this.onTap,
    this.isFavorite = false,
    this.onFavoriteTap,
  });

  final Recipe recipe;
  final double? width;
  final VoidCallback? onTap;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  @override
  Widget build(BuildContext context) {
    final favoriteTap = onFavoriteTap;

    return SizedBox(
      width: width,
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x33000000),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 128,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecipeImage(url: recipe.thumbnail),
                    if (recipe.category.isNotEmpty)
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: _CategoryTag(
                          label: RecipeCategory.labelFor(recipe.category),
                        ),
                      ),
                    if (favoriteTap != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: _FavoriteButton(
                          isFavorite: isFavorite,
                          onTap: favoriteTap,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTag extends StatelessWidget {
  const _CategoryTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.daisyDesi,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            size: 20,
            color: AppColors.sengaSengana,
          ),
        ),
      ),
    );
  }
}