import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';
import 'recipe_api.dart';

/// Talks to the Express backend at `$baseUrl/api`, authenticated with the
/// `x-api-key` header.
class HttpRecipeApi implements RecipeApi {
  HttpRecipeApi({
    required String baseUrl,
    required this.apiKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _base = Uri.parse(
         baseUrl.endsWith('/') ? '${baseUrl}api' : '$baseUrl/api',
       ),
       _client = client ?? http.Client();

  final Uri _base;
  final String apiKey;
  final http.Client _client;
  final Duration timeout;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'x-api-key': apiKey,
  };

  Uri _uri(String path, [Map<String, String>? query]) => _base.replace(
    path: '${_base.path}$path',
    queryParameters: (query == null || query.isEmpty) ? null : query,
  );

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
    } on TimeoutException {
      throw const ApiException('The server took too long to respond.');
    } catch (_) {
      throw const ApiException(
        "Can't reach the server. Check your connection.",
      );
    }

    Object? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final serverMessage = decoded is Map ? decoded['error'] : null;
      throw ApiException(
        serverMessage is String && serverMessage.trim().isNotEmpty
            ? serverMessage
            : _fallbackMessage(response.statusCode),
        statusCode: response.statusCode,
      );
    }
    return decoded;
  }

  static String _fallbackMessage(int status) => switch (status) {
    401 || 403 => 'Not authorised. Check the API key.',
    404 => 'Not found.',
    409 => 'Already exists.',
    >= 500 => 'The server had a problem. Please try again.',
    _ => 'Request failed ($status).',
  };

  static List<Map<String, dynamic>> _list(Object? json) => json is List
      ? [
          for (final e in json)
            if (e is Map<String, dynamic>) e,
        ]
      : const [];

  static Map<String, dynamic> _map(Object? json) =>
      json is Map<String, dynamic> ? json : const {};

  @override
  Future<List<Ingredient>> getIngredients() async =>
      _list(await _send('GET', '/ingredients'))
          .map(Ingredient.fromJson)
          .toList();

  @override
  Future<Ingredient> addIngredient(String name) async {
    final json = _map(
      await _send('POST', '/ingredients', body: {'name': name}),
    );
    return json.isEmpty
        ? Ingredient(id: 0, name: name)
        : Ingredient.fromJson(json);
  }

  @override
  Future<void> updateIngredient(int id, String name) =>
      _send('PUT', '/ingredients/$id', body: {'name': name});

  @override
  Future<void> deleteIngredient(int id) => _send('DELETE', '/ingredients/$id');

  @override
  Future<List<RecipeSummary>> getRecommendations({int limit = 50}) async =>
      _list(await _send('GET', '/recommendations', query: {'limit': '$limit'}))
          .map(RecipeSummary.fromJson)
          .toList();

  @override
  Future<RecipePage> getRecipes({
    String search = '',
    String? category,
    int limit = 30,
    int offset = 0,
  }) async {
    final json = await _send(
      'GET',
      '/recipes',
      query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null && category.isNotEmpty) 'category': category,
        'limit': '$limit',
        'offset': '$offset',
      },
    );
    return RecipePage.fromJson(_map(json));
  }

  @override
  Future<List<String>> getCategories() async {
    final json = await _send('GET', '/categories');
    return json is List
        ? [
            for (final e in json)
              if (e is String && e.isNotEmpty) e,
          ]
        : const [];
  }

  @override
  Future<RecipeDetail> getRecipe(int id) async =>
      RecipeDetail.fromJson(_map(await _send('GET', '/recipes/$id')));

  @override
  Future<List<RecipeSummary>> getSaved() async =>
      _list(await _send('GET', '/saved')).map(RecipeSummary.fromJson).toList();

  @override
  Future<bool> setSaved(int recipeId, bool saved) async {
    final json = _map(
      await _send(saved ? 'PUT' : 'DELETE', '/saved/$recipeId'),
    );
    final value = json['saved'];
    return value is bool ? value : saved;
  }
}
