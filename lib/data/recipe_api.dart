import '../models/models.dart';

/// Everything the app needs from the backend. Implemented by
/// [HttpRecipeApi] (real backend) and [FakeRecipeApi] (in-memory).
abstract interface class RecipeApi {
  Future<List<Ingredient>> getIngredients();
  Future<Ingredient> addIngredient(String name);
  Future<void> updateIngredient(int id, String name);
  Future<void> deleteIngredient(int id);

  /// Recipes with at least one pantry match, best match first.
  Future<List<RecipeSummary>> getRecommendations({int limit = 50});

  Future<RecipePage> getRecipes({
    String search = '',
    String? category,
    int limit = 30,
    int offset = 0,
  });

  Future<List<String>> getCategories();
  Future<RecipeDetail> getRecipe(int id);

  Future<List<RecipeSummary>> getSaved();

  /// Saves or unsaves a recipe; returns the new saved state.
  Future<bool> setSaved(int recipeId, bool saved);
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// Human-readable; safe to show in the UI.
  final String message;
  final int? statusCode;

  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}

/// Turns any error into a short message for the UI.
String errorMessage(Object error) => error is ApiException
    ? error.message
    : 'Something went wrong. Please try again.';
