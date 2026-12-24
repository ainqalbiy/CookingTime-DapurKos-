import 'dart:convert';

import 'package:cookingtime/models/recipe_feedback.dart';
import 'package:cookingtime/services/recipe_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../helpers/fakes.dart';

Matcher apiError(RecipeErrorKind kind) => throwsA(
      isA<RecipeApiException>().having((e) => e.kind, 'kind', kind),
    );

void main() {
  test('lookup membaca resep dari server', () async {
    final service = RecipeService(client: mealClient());

    final recipe = await service.lookup('1');

    expect(recipe?.name, 'Ayam Kecap');
    expect(recipe?.ingredients.single.display, '1 sdm Kecap');
    expect(recipe?.steps, ['Tumis bawang', 'Masukkan ayam']);
  });

  test('data null menghasilkan daftar kosong', () async {
    final service = RecipeService(
      client: MockClient((_) async => http.Response('{"data":null}', 200)),
    );

    expect(await service.searchByName('xyz'), isEmpty);
  });

  test('status 500 menjadi error server', () async {
    final service = RecipeService(
      client: MockClient((_) async => http.Response('', 500)),
    );

    await expectLater(
      service.searchByName('a'),
      apiError(RecipeErrorKind.server),
    );
  });

  test('respons lambat menjadi error timeout', () async {
    final service = RecipeService(
      timeout: const Duration(milliseconds: 10),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      service.searchByName('a'),
      apiError(RecipeErrorKind.timeout),
    );
  });

  test('submitFeedback mengirim POST', () async {
    late http.Request sent;
    final service = RecipeService(
      client: MockClient((request) async {
        sent = request;
        return http.Response('{"id":101}', 201);
      }),
    );

    final receipt = await service.submitFeedback(
      const RecipeFeedback(message: 'Resepnya membantu', rating: 5),
    );

    expect(sent.method, 'POST');
    expect((jsonDecode(sent.body) as Map)['rating'], 5);
    expect(receipt.id, '101');
  });
}
