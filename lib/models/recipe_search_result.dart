import 'recipe.dart';

/// Hasil pencarian beserta keterangan asalnya.
///
/// [query] dan [category] adalah pencarian yang menghasilkan [recipes].
/// [fromCache] bernilai true bila data berasal dari cache SQLite karena
/// permintaan ke server gagal.
class RecipeSearchResult {
  const RecipeSearchResult({
    required this.recipes,
    this.query = '',
    this.category,
    this.fromCache = false,
  });

  final List<Recipe> recipes;
  final String query;
  final String? category;
  final bool fromCache;

  bool get isEmpty => recipes.isEmpty;
}