import 'package:cookingtime/models/recipe_note.dart';
import 'package:cookingtime/storage/database_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fakes.dart';

RecipeNote note(String content, int updatedAt) => RecipeNote(
      id: 'n1',
      userId: 'u1',
      recipeId: '1',
      recipeName: 'Ayam Kecap',
      content: content,
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAt),
    );

void main() {
  late DatabaseHelper database;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    database = DatabaseHelper(databasePath: inMemoryDatabasePath);
  });

  tearDown(() => database.close());

  test('favorit terpisah per pengguna', () async {
    await database.upsertFavorite('u1', sampleRecipe);

    expect(await database.getFavorites('u1'), hasLength(1));
    expect(await database.getFavorites('u2'), isEmpty);
  });

  test('favorit yang dihapus tetap menunggu sinkronisasi', () async {
    await database.upsertFavorite('u1', sampleRecipe);
    await database.markFavoriteDeleted('u1', sampleRecipe.id);

    expect(await database.getFavorites('u1'), isEmpty);
    final pending = await database.getPendingFavorites('u1');
    expect(pending.single.isDeleted, isTrue);
  });

  test('catatan dari cloud mengikuti last-write-wins', () async {
    await database.insertNote(note('lokal', 2000));

    expect(
      await database.applyRemoteNote(note('lama', 1500)),
      RemoteApplyResult.localNewer,
    );
    expect(
      await database.applyRemoteNote(note('baru', 3000)),
      RemoteApplyResult.applied,
    );
    expect((await database.getNotes('u1')).single.content, 'baru');
  });
}
