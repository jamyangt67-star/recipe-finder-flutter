
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String serverUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://recipe-finder-backend-indol.vercel.app',
  );

  static const String apiKey = String.fromEnvironment('API_KEY');

  static const String baseUrl = '$serverUrl/api/ingredients';

  static const Map<String, String> headers = {
    'Content-Type': 'application/json',
    'x-api-key': apiKey,
  };

  // READ - Get all ingredients
  static Future<List<dynamic>> getIngredients() async {
    final response = await http.get(
      Uri.parse(baseUrl),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load ingredients');
    }
  }

  // CREATE - Add ingredient
  static Future<void> addIngredient(String name) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: headers,
      body: jsonEncode({'name': name}),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add ingredient');
    }
  }

  // UPDATE - Edit ingredient
  static Future<void> updateIngredient(int id, String name) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: headers,
      body: jsonEncode({'name': name}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update ingredient');
    }
  }

  // DELETE - Remove ingredient
  static Future<void> deleteIngredient(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/$id'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete ingredient');
    }
  }

  // RECOMMEND - Get recommended recipes
  static Future<List<dynamic>> getRecommendations() async {
    final response = await http.get(
      Uri.parse('$serverUrl/api/recommendations'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load recommendations');
    }
  }
}
