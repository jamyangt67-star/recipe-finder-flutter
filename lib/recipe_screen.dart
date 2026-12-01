import 'package:flutter/material.dart';

import 'services/api_service.dart';

class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key});

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  List<dynamic> _recipes = [];

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  // Retrieve recommended recipes
  Future<void> _loadRecipes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final recipes = await ApiService.getRecommendations();

      if (!mounted) return;

      setState(() {
        _recipes = recipes;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Failed to load recipes';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Display recipe details
  void _showRecipeDetails(dynamic recipe) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(recipe['name']),

          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cooking time: ${recipe['cooking_time']} minutes'),

                const SizedBox(height: 15),

                const Text(
                  'Required Ingredients',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                Text(recipe['required_ingredients'].join(', ')),

                const SizedBox(height: 15),

                const Text(
                  'Available Ingredients',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),

                Text(
                  recipe['available_ingredients'].isEmpty
                      ? 'None'
                      : recipe['available_ingredients'].join(', '),
                ),

                const SizedBox(height: 15),

                const Text(
                  'Missing Ingredients',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),

                Text(
                  recipe['missing_ingredients'].isEmpty
                      ? 'None'
                      : recipe['missing_ingredients'].join(', '),
                ),

                const SizedBox(height: 15),

                const Text(
                  'Cooking Instructions',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),

                Text(recipe['instructions']),
              ],
            ),
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // Display recommended recipes
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recommended Recipes'),

        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadRecipes,
          ),
        ],
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : _recipes.isEmpty
          ? const Center(child: Text('No recipes found'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _recipes.length,

              itemBuilder: (context, index) {
                final recipe = _recipes[index];

                final int match = recipe['match_percentage'];

                final List missing = recipe['missing_ingredients'];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),

                  child: InkWell(
                    onTap: () {
                      _showRecipeDetails(recipe);
                    },

                    child: Padding(
                      padding: const EdgeInsets.all(16),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Row(
                            children: [
                              const Icon(Icons.restaurant_menu),

                              const SizedBox(width: 10),

                              Expanded(
                                child: Text(
                                  recipe['name'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              const Icon(Icons.chevron_right),
                            ],
                          ),

                          const SizedBox(height: 10),

                          Text('Cooking time: ${recipe['cooking_time']} min'),

                          const SizedBox(height: 10),

                          Text(
                            '$match% Match',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: match == 100
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),

                          const SizedBox(height: 8),

                          LinearProgressIndicator(
                            value: match / 100,
                            color: match == 100 ? Colors.green : Colors.orange,
                          ),

                          const SizedBox(height: 10),

                          Text(
                            missing.isEmpty
                                ? 'All listed ingredients available!'
                                : 'Missing: ${missing.join(', ')}',

                            style: TextStyle(
                              color: missing.isEmpty
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
