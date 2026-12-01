import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project/data/http_recipe_api.dart';
import 'package:project/data/recipe_api.dart';

void main() {
  test('builds recipe queries and parses recipe pages', () async {
    late http.Request seen;
    final api = HttpRecipeApi(
      baseUrl: 'https://example.test',
      client: MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 1,
                'name': 'Shakshuka',
                'area': null,
                'image_url': '',
                'missing_ingredients': null,
                'match_percentage': 66.6,
              },
            ],
            'total': 41,
          }),
          200,
        );
      }),
    );

    final page = await api.getRecipes(search: ' egg ', category: 'Vegetarian');

    expect(seen.headers.containsKey('x-api-key'), isFalse);
    expect(seen.url.path, '/api/recipes');
    expect(seen.url.queryParameters, {
      'search': 'egg',
      'category': 'Vegetarian',
      'limit': '30',
      'offset': '0',
    });
    expect(page.total, 41);
    final item = page.items.single;
    expect(item.name, 'Shakshuka');
    expect(item.area, isNull);
    expect(item.imageUrl, isNull);
    expect(item.missingIngredients, isEmpty);
    expect(item.matchPercentage, 67);
  });

  test('surfaces the server error message', () async {
    final api = HttpRecipeApi(
      baseUrl: 'https://example.test/',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'error': 'Ingredient already exists'}),
          409,
        ),
      ),
    );

    await expectLater(
      api.addIngredient('Eggs'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Ingredient already exists')
            .having((e) => e.isConflict, 'isConflict', true),
      ),
    );
  });

  test('save and unsave use PUT and DELETE', () async {
    final calls = <String>[];
    final api = HttpRecipeApi(
      baseUrl: 'https://example.test',
      client: MockClient((r) async {
        calls.add('${r.method} ${r.url.path}');
        return http.Response(jsonEncode({'saved': r.method == 'PUT'}), 200);
      }),
    );

    expect(await api.setSaved(52772, true), isTrue);
    expect(await api.setSaved(52772, false), isFalse);
    expect(calls, ['PUT /api/saved/52772', 'DELETE /api/saved/52772']);
  });

  test('parses recipe detail with nulls', () async {
    final api = HttpRecipeApi(
      baseUrl: 'https://example.test',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'id': '7',
            'name': 'Corba',
            'tags': null,
            'youtube_url': null,
            'source_url': '',
            'steps': ['Fry onion', '', 'Add lentils'],
            'ingredients': [
              {
                'name': 'Salt',
                'measure': null,
                'in_pantry': false,
                'staple': true,
              },
              {'name': 'Lentils', 'measure': '1 cup', 'in_pantry': true},
            ],
          }),
          200,
        ),
      ),
    );

    final r = await api.getRecipe(7);
    expect(r.id, 7);
    expect(r.tags, isEmpty);
    expect(r.youtubeUrl, isNull);
    expect(r.sourceUrl, isNull);
    expect(r.steps, ['Fry onion', 'Add lentils']);
    expect(r.ingredients.first.staple, isTrue);
    expect(r.ingredients.last.inPantry, isTrue);
  });
}
