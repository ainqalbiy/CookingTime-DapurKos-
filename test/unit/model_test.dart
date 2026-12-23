import 'package:cookingtime/models/favorite.dart';
import 'package:cookingtime/models/recipe.dart';
import 'package:cookingtime/models/recipe_category.dart';
import 'package:cookingtime/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('Recipe.toJson dan fromJson menghasilkan data yang sama', () {
    final copy = Recipe.fromJson(sampleRecipe.toJson());

    expect(copy.id, sampleRecipe.id);
    expect(copy.name, sampleRecipe.name);
    expect(copy.category, sampleRecipe.category);
    expect(copy.ingredients, sampleRecipe.ingredients);
    expect(copy.hasDetails, isTrue);
  });

  test('Recipe.steps membuang baris penomoran', () {
    const recipe = Recipe(
      id: '2',
      name: 'Uji',
      instructions: 'STEP 1\r\nIris bawang\r\n\r\n2.\r\nGoreng',
    );

    expect(recipe.steps, ['Iris bawang', 'Goreng']);
  });

  test('Favorite dibaca kembali dari dokumen cloud', () {
    final time = DateTime.fromMillisecondsSinceEpoch(1000);
    final favorite = Favorite(
      userId: 'u1',
      recipe: sampleRecipe,
      savedAt: time,
      updatedAt: time,
    );

    final copy = Favorite.fromJson('u1', favorite.toJson());

    expect(copy.id, 'u1_1');
    expect(copy.recipe.name, 'Ayam Kecap');
    expect(copy.isSynced, isTrue);
    expect(copy.isDeleted, isFalse);
  });

  test('RecipeCategory memberi label Indonesia', () {
    expect(RecipeCategory.labelFor('chicken'), 'Makan Malam');
    expect(RecipeCategory.isSupported('Seafood'), isFalse);
  });

  test('Validators menolak input yang tidak valid', () {
    expect(Validators.email('salah'), isNotNull);
    expect(Validators.email('a@b.com'), isNull);
    expect(Validators.password('12345'), isNotNull);
    expect(Validators.note('   '), isNotNull);
    expect(Validators.confirmPassword('abcdef', 'abcdeg'), isNotNull);
  });
}
