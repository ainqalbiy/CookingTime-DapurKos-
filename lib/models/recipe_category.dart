/// Kategori resep di aplikasi.
///
/// CookingTime hanya memakai lima kategori ([supportedNames]). Daftar ini
/// dan [_labels] adalah satu-satunya tempat untuk mengubah kategori yang
/// didukung beserta label tampilannya.
class RecipeCategory {
  const RecipeCategory({
    required this.id,
    required this.name,
    this.thumbnail = '',
    this.description = '',
  });

  /// Kategori API yang didukung, sesuai urutan tampil.
  static const List<String> supportedNames = [
    'Breakfast',
    'Beef',
    'Chicken',
    'Dessert',
    'Vegan',
  ];

  /// Slug kategori pada API resep untuk tiap kategori aplikasi. Kategori
  /// API di luar daftar ini (sambal dan saus) tidak ditampilkan.
  static const Map<String, List<String>> apiSlugs = {
    'Breakfast': ['nasi-olahan-beras', 'mie-pasta-olahan-tepung'],
    'Beef': ['daging-sapi-kambing'],
    'Chicken': ['ayam-unggas', 'ikan-seafood'],
    'Dessert': ['kudapan-jajanan-pasar', 'minuman-segar-hangat'],
    'Vegan': ['sayuran-tumisan', 'sup-soto', 'tahu-tempe-telur'],
  };

  /// Kategori aplikasi untuk slug API, atau null bila tidak didukung.
  static String? nameForSlug(String slug) {
    for (final entry in apiSlugs.entries) {
      if (entry.value.contains(slug)) return entry.key;
    }
    return null;
  }

  /// Label tampilan berbahasa Indonesia. Nama asli tetap dipakai untuk
  /// memanggil API.
  static const Map<String, String> _labels = {
    'Breakfast': 'Sarapan',
    'Beef': 'Makan Siang',
    'Chicken': 'Makan Malam',
    'Dessert': 'Dessert',
    'Vegan': 'Diet',
  };

  /// True jika [name] termasuk kategori yang didukung (tanpa membedakan
  /// huruf besar/kecil).
  static bool isSupported(String name) {
    final lower = name.toLowerCase();
    return supportedNames.any((n) => n.toLowerCase() == lower);
  }

  /// Urutan tampil kategori. Kategori tak dikenal diletakkan paling akhir.
  static int orderOf(String name) {
    final lower = name.toLowerCase();
    final index = supportedNames.indexWhere((n) => n.toLowerCase() == lower);
    return index == -1 ? supportedNames.length : index;
  }

  /// Label tampilan untuk nama kategori API (misalnya kategori pada
  /// sebuah resep). Kategori tak dikenal ditampilkan apa adanya.
  static String labelFor(String name) {
    final lower = name.toLowerCase();
    for (final entry in _labels.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return name;
  }

  final String id;

  /// Nama asli dari API (dipakai sebagai kunci filter).
  final String name;
  final String thumbnail;
  final String description;

  /// Label untuk ditampilkan di antarmuka.
  String get label => labelFor(name);

  factory RecipeCategory.fromJson(Map<String, dynamic> json) {
    String text(String key) => (json[key] ?? '').toString().trim();

    return RecipeCategory(
      id: text('idCategory'),
      name: text('strCategory'),
      thumbnail: text('strCategoryThumb'),
      description: text('strCategoryDescription'),
    );
  }

  Map<String, dynamic> toJson() => {
        'idCategory': id,
        'strCategory': name,
        'strCategoryThumb': thumbnail,
        'strCategoryDescription': description,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecipeCategory && other.id == id && other.name == name);

  @override
  int get hashCode => Object.hash(id, name);
}