import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cookingtime/models/favorite.dart';
import 'package:cookingtime/models/recipe.dart';
import 'package:cookingtime/models/recipe_note.dart';
import 'package:cookingtime/models/recipe_search_result.dart';
import 'package:cookingtime/services/firebase_service.dart';
import 'package:cookingtime/services/firestore_service.dart';
import 'package:cookingtime/services/repository.dart';
import 'package:cookingtime/storage/database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resep lengkap untuk pengujian (tanpa gambar agar tidak memakai jaringan).
const Recipe sampleRecipe = Recipe(
  id: '1',
  name: 'Ayam Kecap',
  category: 'Chicken',
  area: 'Indonesian',
  instructions: 'Tumis bawang\nMasukkan ayam',
  ingredients: [RecipeIngredient(name: 'Kecap', measure: '1 sdm')],
);

/// SharedPreferences di memori.
class FakeSharedPreferences extends Fake implements SharedPreferencesAsync {
  final Map<String, Object> values = {};

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<List<String>?> getStringList(String key) async =>
      values[key] as List<String>?;

  @override
  Future<void> setStringList(String key, List<String> value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

/// Cache pencarian di memori (pengganti SQLite untuk menguji state).
class FakeCacheDatabase extends Fake implements DatabaseHelper {
  RecipeSearchResult? cache;

  @override
  Future<void> replaceRecipeCache(
    List<Recipe> recipes, {
    required String query,
    String? category,
  }) async {
    cache = RecipeSearchResult(
      recipes: recipes,
      query: query,
      category: category,
      fromCache: true,
    );
  }

  @override
  Future<RecipeSearchResult?> readRecipeCache() async => cache;
}

class FakeAuthService extends Fake implements AppFirebaseService {
  @override
  Stream<User?> get userChanges => const Stream<User?>.empty();
}

class FakeFavoritesRepository extends Fake implements Repository {
  FakeFavoritesRepository(this.favorites);

  final List<Favorite> favorites;

  @override
  Stream<List<Favorite>> watchFavorites(String userId) =>
      Stream.value(favorites);
}

class FakeFirestoreService extends Fake implements AppFirestoreService {
  @override
  Stream<List<Favorite>> watchFavorites(String userId) =>
      const Stream<List<Favorite>>.empty();

  @override
  Stream<List<RecipeNote>> watchNotes(String userId) =>
      const Stream<List<RecipeNote>>.empty();
}

class FakeConnectivity extends Fake implements Connectivity {
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async =>
      [ConnectivityResult.none];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream<List<ConnectivityResult>>.empty();
}

/// Tiruan API resep. Hanya kategori ayam-unggas yang berisi [sampleRecipe].
/// Bila [isOffline] mengembalikan true, setiap permintaan gagal.
http.Client mealClient({bool Function()? isOffline}) {
  const summary = {
    'id': '1',
    'name': 'Ayam Kecap',
    'origin': 'Indonesian',
    'category': {'slug': 'ayam-unggas', 'name': 'Ayam & Unggas'},
  };
  const detail = {
    ...summary,
    'ingredientGroups': [
      {
        'orderIndex': 0,
        'ingredients': [
          {'name': 'Kecap', 'amount': 1, 'unit': 'sdm', 'orderIndex': 0},
        ],
      },
    ],
    'steps': [
      {'stepNumber': 2, 'instruction': 'Masukkan ayam'},
      {'stepNumber': 1, 'instruction': 'Tumis bawang'},
    ],
  };

  return MockClient((request) async {
    if (isOffline?.call() ?? false) {
      throw http.ClientException('offline');
    }
    final Object body;
    if (request.url.path.endsWith('/recipes')) {
      final slug = request.url.queryParameters['category'];
      body = {
        'data': slug == null || slug == 'ayam-unggas' ? [summary] : <Object>[],
      };
    } else {
      body = {'data': detail};
    }
    return http.Response(jsonEncode(body), 200);
  });
}
