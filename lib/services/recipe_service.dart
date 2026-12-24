import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/recipe.dart';
import '../models/recipe_category.dart';
import '../models/recipe_feedback.dart';

/// Jenis kesalahan saat memanggil API.
enum RecipeErrorKind { timeout, network, server, parse }

/// Kesalahan API. [message] berisi keterangan teknis untuk log;
/// pesan untuk pengguna ditentukan oleh StateView berdasarkan [kind].
class RecipeApiException implements Exception {
  const RecipeApiException(this.kind, this.message);

  final RecipeErrorKind kind;
  final String message;

  @override
  String toString() => 'RecipeApiException($kind): $message';
}

/// Klien REST: API Resep Masakan (bahasa Indonesia) untuk resep (GET) dan
/// JSONPlaceholder sebagai API simulasi untuk operasi tulis (POST masukan).
class RecipeService {
  RecipeService({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  /// API publik tanpa kunci.
  /// Sumber: github.com/Aldikurniawan19/api-resep-masakan
  static const String _baseUrl =
      'https://api-resep-masakan.vercel.app/api/v1';

  /// Jumlah resep yang diambil per kategori API.
  static const String _perSlug = '20';

  /// API simulasi: menerima POST dan membalas 201, tetapi tidak menyimpan.
  static const String _feedbackUrl =
      'https://jsonplaceholder.typicode.com/posts';

  final http.Client _client;

  /// Batas waktu tiap permintaan.
  final Duration timeout;

  // ---------------------------------------------------------------------
  // GET: API Resep Masakan
  // ---------------------------------------------------------------------

  /// Mencari resep berdasarkan nama, asal, atau bahan. Hasilnya ringkasan
  /// (tanpa bahan dan langkah); lengkapnya diambil lewat [lookup].
  Future<List<Recipe>> searchByName(String name) async {
    final json = await _getJson('recipes', {'search': name, 'limit': '100'});
    return _parseList(json);
  }

  /// Mengambil resep yang namanya diawali [letter].
  Future<List<Recipe>> searchByFirstLetter(String letter) async {
    final recipes = await searchByName(letter);
    final prefix = letter.toLowerCase();
    return recipes
        .where((r) => r.name.toLowerCase().startsWith(prefix))
        .toList();
  }

  /// Mengambil ringkasan resep dalam satu kategori aplikasi. Bila kategori
  /// itu mencakup beberapa kategori API, hasilnya disusun berselang-seling.
  Future<List<Recipe>> filterByCategory(String category) async {
    final slugs = RecipeCategory.apiSlugs[category] ?? const <String>[];
    final groups = await Future.wait(
      slugs.map((slug) async {
        final json = await _getJson(
          'recipes',
          {'category': slug, 'limit': _perSlug},
        );
        return _parseList(json, fallbackCategory: category);
      }),
    );

    final result = <Recipe>[];
    for (var i = 0; groups.any((g) => i < g.length); i++) {
      for (final group in groups) {
        if (i < group.length) result.add(group[i]);
      }
    }
    return result;
  }

  /// Mengambil resep lengkap berdasarkan id, atau null jika tidak ada.
  Future<Recipe?> lookup(String id) async {
    final json = await _getJson('recipes/${Uri.encodeComponent(id)}');
    final data = json['data'];
    return data is Map<String, dynamic> ? _parseRecipe(data) : null;
  }

  /// Daftar kategori aplikasi, dengan foto resep pertama tiap kategori
  /// sebagai gambarnya.
  Future<List<RecipeCategory>> fetchCategories() {
    return Future.wait(
      RecipeCategory.apiSlugs.entries.map((entry) async {
        final json = await _getJson(
          'recipes',
          {'category': entry.value.first, 'limit': '1'},
        );
        final recipes = _parseList(json);
        return RecipeCategory(
          id: entry.key,
          name: entry.key,
          thumbnail: recipes.isEmpty ? '' : recipes.first.thumbnail,
        );
      }),
    );
  }

  // ---------------------------------------------------------------------
  // POST: API simulasi
  // ---------------------------------------------------------------------

  /// Mengirim masukan pengguna (request tulis). Mengembalikan tanda terima
  /// dari server.
  Future<FeedbackReceipt> submitFeedback(RecipeFeedback feedback) async {
    final uri = Uri.parse(_feedbackUrl);
    final json = await _requestJson(
      uri,
      () => _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Accept': 'application/json',
        },
        body: jsonEncode(feedback.toJson()),
      ),
      okStatus: const {200, 201},
    );
    return FeedbackReceipt.fromJson(json);
  }

  // ---------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------

  List<Recipe> _parseList(
    Map<String, dynamic> json, {
    String? fallbackCategory,
  }) {
    final raw = json['data'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((m) => _parseRecipe(m, fallbackCategory: fallbackCategory))
        .toList();
  }

  /// Mengubah JSON API menjadi [Recipe] yang dipakai seluruh aplikasi.
  Recipe _parseRecipe(
    Map<String, dynamic> json, {
    String? fallbackCategory,
  }) {
    final category = _map(json['category']);
    final appCategory = RecipeCategory.nameForSlug(_text(category['slug']));
    final cuisine = _text(_map(json['cuisineType'])['name']);

    final ingredients = <RecipeIngredient>[];
    for (final group in _sorted(json['ingredientGroups'], 'orderIndex')) {
      for (final item in _sorted(group['ingredients'], 'orderIndex')) {
        final name = _text(item['name']);
        final notes = _text(item['notes']);
        if (name.isEmpty) {
          final raw = _text(item['rawText']);
          if (raw.isNotEmpty) {
            ingredients.add(RecipeIngredient(name: raw, measure: ''));
          }
          continue;
        }
        ingredients.add(
          RecipeIngredient(
            name: notes.isEmpty ? name : '$name ($notes)',
            measure: [_text(item['amount']), _text(item['unit'])]
                .where((part) => part.isNotEmpty)
                .join(' '),
          ),
        );
      }
    }

    // Satu langkah per baris (dibaca kembali oleh Recipe.steps).
    final steps = <String>[];
    for (final step in _sorted(json['steps'], 'stepNumber')) {
      final title = _text(step['title']);
      final instruction = _text(step['instruction']);
      final line = instruction.isEmpty
          ? _text(step['rawText'])
          : title.isEmpty
              ? instruction
              : '$title: $instruction';
      if (line.isNotEmpty) steps.add(line.replaceAll(RegExp(r'\s+'), ' '));
    }

    return Recipe(
      id: _text(json['id']),
      name: _text(json['name']),
      category:
          appCategory ?? fallbackCategory ?? _text(category['name']),
      area: _text(json['origin']),
      instructions: steps.join('\n'),
      thumbnail: _text(json['imageUrl']),
      tags: cuisine.isEmpty ? const [] : [cuisine],
      ingredients: ingredients,
    );
  }

  static String _text(Object? value) {
    if (value == null) return '';
    // 1.0 ditampilkan sebagai 1.
    if (value is double && value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString().trim();
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static List<Map<String, dynamic>> _sorted(Object? value, String key) {
    if (value is! List) return const [];
    int order(Map<String, dynamic> m) {
      final v = m[key];
      return v is num ? v.toInt() : 0;
    }

    return value.whereType<Map<String, dynamic>>().toList()
      ..sort((a, b) => order(a).compareTo(order(b)));
  }

  Future<Map<String, dynamic>> _getJson(
    String path, [
    Map<String, String>? query,
  ]) {
    final uri = Uri.parse('$_baseUrl/$path').replace(queryParameters: query);
    return _requestJson(
      uri,
      () => _client.get(uri, headers: {'Accept': 'application/json'}),
    );
  }

  /// Menjalankan permintaan dengan batas waktu dan mengubah semua kegagalan
  /// menjadi [RecipeApiException].
  Future<Map<String, dynamic>> _requestJson(
    Uri uri,
    Future<http.Response> Function() send, {
    Set<int> okStatus = const {200},
  }) async {
    try {
      final response = await send().timeout(timeout);

      if (!okStatus.contains(response.statusCode)) {
        throw RecipeApiException(
          RecipeErrorKind.server,
          'Server membalas kode ${response.statusCode} untuk $uri',
        );
      }

      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
      if (decoded is! Map<String, dynamic>) {
        throw const RecipeApiException(
          RecipeErrorKind.parse,
          'Respons bukan objek JSON.',
        );
      }
      return decoded;
    } on RecipeApiException {
      rethrow;
    } on TimeoutException {
      throw RecipeApiException(
        RecipeErrorKind.timeout,
        'Tidak ada respons dalam ${timeout.inSeconds} detik untuk $uri',
      );
    } on IOException catch (e) {
      throw RecipeApiException(RecipeErrorKind.network, e.toString());
    } on http.ClientException catch (e) {
      throw RecipeApiException(RecipeErrorKind.network, e.message);
    } on FormatException catch (e) {
      throw RecipeApiException(RecipeErrorKind.parse, e.message);
    }
  }

  void dispose() => _client.close();
}