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

/// Klien REST: TheMealDB untuk resep (GET) dan JSONPlaceholder sebagai API
/// simulasi untuk operasi tulis (POST masukan).
class RecipeService {
  RecipeService({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  /// Kunci uji "1" untuk pengembangan (tanpa pendaftaran).
  static const String _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  /// API simulasi: menerima POST dan membalas 201, tetapi tidak menyimpan.
  static const String _feedbackUrl =
      'https://jsonplaceholder.typicode.com/posts';

  final http.Client _client;

  /// Batas waktu tiap permintaan.
  final Duration timeout;

  // ---------------------------------------------------------------------
  // GET: TheMealDB
  // ---------------------------------------------------------------------

  /// Mencari resep berdasarkan nama (data lengkap).
  Future<List<Recipe>> searchByName(String name) async {
    final json = await _getJson('search.php', {'s': name});
    return _parseMeals(json);
  }

  /// Mengambil resep yang namanya diawali [letter] (data lengkap).
  Future<List<Recipe>> searchByFirstLetter(String letter) async {
    final json = await _getJson('search.php', {'f': letter});
    return _parseMeals(json);
  }

  /// Mengambil resep dalam satu kategori. Hasilnya hanya berisi id, nama,
  /// gambar, dan kategori (tanpa bahan dan langkah).
  Future<List<Recipe>> filterByCategory(String category) async {
    final json = await _getJson('filter.php', {'c': category});
    return _parseMeals(json, fallbackCategory: category);
  }

  /// Mengambil resep lengkap berdasarkan id, atau null jika tidak ada.
  Future<Recipe?> lookup(String id) async {
    final json = await _getJson('lookup.php', {'i': id});
    final meals = _parseMeals(json);
    return meals.isEmpty ? null : meals.first;
  }

  /// Mengambil seluruh kategori resep.
  Future<List<RecipeCategory>> fetchCategories() async {
    final json = await _getJson('categories.php');
    final raw = json['categories'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(RecipeCategory.fromJson)
        .toList();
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

  List<Recipe> _parseMeals(
    Map<String, dynamic> json, {
    String? fallbackCategory,
  }) {
    final raw = json['meals'];
    // TheMealDB mengembalikan null (atau teks) jika tidak ada hasil.
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map((m) => Recipe.fromJson(m, fallbackCategory: fallbackCategory))
        .toList();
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