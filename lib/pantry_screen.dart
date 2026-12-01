import 'package:flutter/material.dart';

import 'services/api_service.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final TextEditingController _ingredientController = TextEditingController();

  List<dynamic> _ingredients = [];

  bool _isLoading = true;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadIngredients();
  }

  // Display error message
  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // READ - Load ingredients
  Future<void> _loadIngredients() async {
    try {
      final ingredients = await ApiService.getIngredients();

      if (!mounted) return;

      setState(() {
        _ingredients = ingredients;
      });
    } catch (e) {
      _showError('Failed to load ingredients: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // CREATE - Add ingredient
  Future<void> _addIngredient() async {
    final ingredient = _ingredientController.text.trim();

    if (ingredient.isEmpty || _isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await ApiService.addIngredient(ingredient);

      if (!mounted) return;

      _ingredientController.clear();
      await _loadIngredients();
    } catch (e) {
      _showError('Failed to add ingredient: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // DELETE - Remove ingredient
  Future<void> _deleteIngredient(int index) async {
    if (_isBusy) return;

    final int id = _ingredients[index]['id'];

    setState(() {
      _isBusy = true;
    });

    try {
      await ApiService.deleteIngredient(id);
      await _loadIngredients();
    } catch (e) {
      _showError('Failed to delete ingredient: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  // UPDATE - Edit ingredient
  Future<void> _editIngredient(int index) async {
    if (_isBusy) return;

    final int id = _ingredients[index]['id'];

    final editController = TextEditingController(
      text: _ingredients[index]['name'],
    );

    final String? newIngredient = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Ingredient'),
          content: TextField(
            controller: editController,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Ingredient',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final ingredient = editController.text.trim();

                if (ingredient.isNotEmpty) {
                  Navigator.pop(context, ingredient);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (!mounted || newIngredient == null) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await ApiService.updateIngredient(id, newIngredient);
      await _loadIngredients();
    } catch (e) {
      _showError('Failed to update ingredient: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    super.dispose();
  }

  // Display pantry screen
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Pantry'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isBusy ? null : _loadIngredients,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _ingredientController,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Ingredient',
                      hintText: 'e.g. Chicken',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.restaurant),
                    ),
                  ),

                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isBusy ? null : _addIngredient,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Ingredient'),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Expanded(
                    child: ListView.builder(
                      itemCount: _ingredients.length,
                      itemBuilder: (context, index) {
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.kitchen),
                            title: Text(_ingredients[index]['name']),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _editIngredient(index),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _deleteIngredient(index),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
