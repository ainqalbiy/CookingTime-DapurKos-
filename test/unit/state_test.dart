import 'package:cookingtime/services/recipe_service.dart';
import 'package:cookingtime/state/recipe_provider.dart';
import 'package:cookingtime/state/theme_provider.dart';
import 'package:cookingtime/storage/preferences_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeSharedPreferences store;
  late PreferencesHelper preferences;

  setUp(() {
    store = FakeSharedPreferences();
    preferences = PreferencesHelper(preferences: store);
  });

  test('riwayat pencarian tanpa duplikat dan terbaru di depan', () async {
    await preferences.addSearchQuery('ayam');
    await preferences.addSearchQuery('kue');
    final history = await preferences.addSearchQuery('AYAM');

    expect(history, ['AYAM', 'kue']);
  });

  test('ThemeProvider menyimpan pilihan tema', () async {
    final theme = ThemeProvider(preferences);

    await theme.setThemeMode(ThemeMode.dark);

    expect(theme.themeMode, ThemeMode.dark);
    expect(await preferences.getThemeName(), 'dark');
  });

  test('Coba lagi pada Cari meminta ulang ke server', () async {
    var offline = true;
    final provider = RecipeProvider(
      RecipeService(client: mealClient(isOffline: () => offline)),
      FakeCacheDatabase(),
      preferences,
    );
    await expectLater(
      provider.searchFuture,
      throwsA(isA<RecipeApiException>()),
    );
    await Future<void>.delayed(Duration.zero);

    offline = false;
    provider.reloadSearch();
    final result = await provider.searchFuture;

    expect(result.fromCache, isFalse);
    expect(result.recipes.single.name, 'Ayam Kecap');
  });

  test('pencarian offline memakai cache terakhir', () async {
    var offline = false;
    final provider = RecipeProvider(
      RecipeService(client: mealClient(isOffline: () => offline)),
      FakeCacheDatabase(),
      preferences,
    );
    await provider.searchFuture;

    offline = true;
    provider.search('ayam');
    final result = await provider.searchFuture;

    expect(result.fromCache, isTrue);
    expect(result.recipes.single.name, 'Ayam Kecap');
  });
}
