import 'dart:async';

import '../models/models.dart';
import 'recipe_api.dart';
import 'sample_recipes.dart';

/// In-memory backend with real TheMealDB sample data. Mirrors the server's
/// matching rules: case-insensitive name match, staples shown but excluded
/// from counts. Run the app with `--dart-define=USE_FAKE_API=true` to use it.
class FakeRecipeApi implements RecipeApi {
  FakeRecipeApi({
    this.latency = Duration.zero,
    List<String> pantry = defaultPantry,
    Set<int> saved = const {},
    this.recipes = sampleRecipes,
    this.categories = sampleCategories,
  }) : _saved = {...saved} {
    for (final name in pantry) {
      _pantry.add(Ingredient(id: _nextId++, name: name));
    }
  }

  static const defaultPantry = [
    'Chicken breasts',
    'Eggs',
    'Garlic',
    'Onion',
    'Spaghetti',
    'Parmesan',
    'Butter',
    'Tomatoes',
  ];

  static const staples = {
    'salt',
    'sea salt',
    'water',
    'pepper',
    'black pepper',
  };

  final Duration latency;
  final List<Map<String, Object?>> recipes;
  final List<String> categories;
  final List<Ingredient> _pantry = [];
  final Set<int> _saved;
  int _nextId = 1;

  Future<void> _wait() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);

  static String _norm(String s) => s.trim().toLowerCase();

  Set<String> get _pantryNames => {for (final i in _pantry) _norm(i.name)};

  List<Map<String, Object?>> _ingredientsOf(Map<String, Object?> r) =>
      (r['ingredients'] as List).cast<Map<String, Object?>>();

  Map<String, Object?> _match(Map<String, Object?> r) {
    final pantry = _pantryNames;
    var total = 0;
    var available = 0;
    final missing = <String>[];
    for (final i in _ingredientsOf(r)) {
      final name = i['name'] as String;
      if (staples.contains(_norm(name))) continue;
      total++;
      if (pantry.contains(_norm(name))) {
        available++;
      } else {
        missing.add(name);
      }
    }
    return {
      'total_ingredients': total,
      'available_count': available,
      'missing_ingredients': missing,
      'match_percentage': total == 0 ? 0 : (available * 100 / total).round(),
      'is_saved': _saved.contains(r['id']),
    };
  }

  RecipeSummary _summary(Map<String, Object?> r) => RecipeSummary.fromJson({
    'id': r['id'],
    'name': r['name'],
    'category': r['category'],
    'area': r['area'],
    'image_url': r['image_url'],
    ..._match(r),
  });

  // Ingredients -------------------------------------------------------------

  @override
  Future<List<Ingredient>> getIngredients() async {
    await _wait();
    return List.of(_pantry);
  }

  @override
  Future<Ingredient> addIngredient(String name) async {
    await _wait();
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ApiException('Name is required', statusCode: 400);
    }
    if (_pantryNames.contains(_norm(trimmed))) {
      throw ApiException('$trimmed is already in your pantry', statusCode: 409);
    }
    final ingredient = Ingredient(id: _nextId++, name: trimmed);
    _pantry.add(ingredient);
    return ingredient;
  }

  @override
  Future<void> updateIngredient(int id, String name) async {
    await _wait();
    final index = _pantry.indexWhere((i) => i.id == id);
    if (index < 0) {
      throw const ApiException('Ingredient not found', statusCode: 404);
    }
    _pantry[index] = Ingredient(id: id, name: name.trim());
  }

  @override
  Future<void> deleteIngredient(int id) async {
    await _wait();
    _pantry.removeWhere((i) => i.id == id);
  }

  // Recipes -----------------------------------------------------------------

  @override
  Future<List<RecipeSummary>> getRecommendations({int limit = 50}) async {
    await _wait();
    final list =
        recipes.map(_summary).where((r) => r.matchPercentage > 0).toList()
          ..sort((a, b) {
            final byMatch = b.matchPercentage.compareTo(a.matchPercentage);
            return byMatch != 0
                ? byMatch
                : a.missingIngredients.length.compareTo(
                    b.missingIngredients.length,
                  );
          });
    return list.take(limit).toList();
  }

  @override
  Future<RecipePage> getRecipes({
    String search = '',
    String? category,
    int limit = 30,
    int offset = 0,
  }) async {
    await _wait();
    final q = _norm(search);
    final matches = recipes.where((r) {
      if (category != null && r['category'] != category) return false;
      if (q.isEmpty) return true;
      if (_norm(r['name'] as String).contains(q)) return true;
      return _ingredientsOf(r)
          .any((i) => _norm(i['name'] as String).contains(q));
    }).toList();
    return RecipePage(
      items: matches.skip(offset).take(limit).map(_summary).toList(),
      total: matches.length,
    );
  }

  @override
  Future<List<String>> getCategories() async {
    await _wait();
    return List.of(categories);
  }

  @override
  Future<RecipeDetail> getRecipe(int id) async {
    await _wait();
    final r = recipes.where((r) => r['id'] == id).firstOrNull;
    if (r == null) {
      throw const ApiException('Recipe not found', statusCode: 404);
    }
    final pantry = _pantryNames;
    return RecipeDetail.fromJson({
      ...r,
      'ingredients': [
        for (final i in _ingredientsOf(r))
          {
            ...i,
            'in_pantry': pantry.contains(_norm(i['name'] as String)),
            'staple': staples.contains(_norm(i['name'] as String)),
          },
      ],
      ..._match(r),
    });
  }

  // Saved -------------------------------------------------------------------

  @override
  Future<List<RecipeSummary>> getSaved() async {
    await _wait();
    return recipes
        .where((r) => _saved.contains(r['id']))
        .map(_summary)
        .toList();
  }

  @override
  Future<bool> setSaved(int recipeId, bool saved) async {
    await _wait();
    saved ? _saved.add(recipeId) : _saved.remove(recipeId);
    return saved;
  }
}
