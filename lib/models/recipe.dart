/// Satu bahan resep beserta takarannya.
class RecipeIngredient {
  const RecipeIngredient({required this.name, required this.measure});

  final String name;
  final String measure;

  /// Contoh: "2 tbsp Soy Sauce". Jika takaran kosong, hanya nama bahan.
  String get display => measure.isEmpty ? name : '$measure $name';

  @override
  bool operator ==(Object other) =>
      other is RecipeIngredient &&
      other.name == name &&
      other.measure == measure;

  @override
  int get hashCode => Object.hash(name, measure);
}

/// Model resep. Dibaca dari JSON TheMealDB oleh [Recipe.fromJson].
///
/// Hasil pencarian per nama dan lookup berisi data lengkap, sedangkan hasil
/// filter kategori hanya berisi id, nama, dan gambar. Gunakan [hasDetails]
/// untuk membedakannya.
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    this.category = '',
    this.area = '',
    this.instructions = '',
    this.thumbnail = '',
    this.tags = const [],
    this.youtubeUrl = '',
    this.ingredients = const [],
  });

  /// Batas pembacaan kolom bahan (API TheMealDB memakai maksimal 20).
  static const int _maxIngredients = 30;

  final String id;
  final String name;
  final String category;
  final String area;
  final String instructions;
  final String thumbnail;
  final List<String> tags;
  final String youtubeUrl;
  final List<RecipeIngredient> ingredients;

  /// Membaca JSON TheMealDB. Nilai yang hilang menjadi string kosong.
  /// [fallbackCategory] dipakai bila JSON tidak memuat kategori
  /// (misalnya hasil filter berdasarkan kategori).
  factory Recipe.fromJson(
    Map<String, dynamic> json, {
    String? fallbackCategory,
  }) {
    String text(String key) => (json[key] ?? '').toString().trim();

    final ingredients = <RecipeIngredient>[];
    for (var i = 1; i <= _maxIngredients; i++) {
      final name = text('strIngredient$i');
      if (name.isEmpty) continue;
      ingredients.add(
        RecipeIngredient(name: name, measure: text('strMeasure$i')),
      );
    }

    final rawTags = text('strTags');
    final tags = rawTags.isEmpty
        ? <String>[]
        : rawTags
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList();

    final category = text('strCategory');

    return Recipe(
      id: text('idMeal'),
      name: text('strMeal'),
      category: category.isEmpty ? (fallbackCategory ?? '') : category,
      area: text('strArea'),
      instructions: text('strInstructions'),
      thumbnail: text('strMealThumb'),
      tags: tags,
      youtubeUrl: text('strYoutube'),
      ingredients: ingredients,
    );
  }

  /// Mengubah ke JSON dengan kunci yang sama seperti API, sehingga
  /// `Recipe.fromJson(recipe.toJson())` menghasilkan resep yang sama.
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'idMeal': id,
      'strMeal': name,
      'strCategory': category,
      'strArea': area,
      'strInstructions': instructions,
      'strMealThumb': thumbnail,
      'strTags': tags.isEmpty ? null : tags.join(','),
      'strYoutube': youtubeUrl,
    };
    for (var i = 0; i < ingredients.length && i < _maxIngredients; i++) {
      map['strIngredient${i + 1}'] = ingredients[i].name;
      map['strMeasure${i + 1}'] = ingredients[i].measure;
    }
    return map;
  }

  /// True jika resep memuat bahan atau instruksi (data lengkap).
  bool get hasDetails => instructions.isNotEmpty || ingredients.isNotEmpty;

  /// Langkah memasak: instruksi dipecah per baris, dengan baris penomoran
  /// murni seperti "STEP 1" atau "2." dibuang.
  List<String> get steps {
    final numbering = RegExp(r'^(step\s*)?\d+[.)]?$', caseSensitive: false);
    return instructions
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !numbering.hasMatch(line))
        .toList();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Recipe && other.id == id);

  @override
  int get hashCode => id.hashCode;
}