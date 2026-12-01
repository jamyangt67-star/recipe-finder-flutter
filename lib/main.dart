import 'package:flutter/material.dart';

import 'pantry_screen.dart';
import 'recipe_screen.dart';

void main() {
  runApp(const RecipeFinderApp());
}

class RecipeFinderApp extends StatelessWidget {
  const RecipeFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Recipe Finder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipe Finder')),

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'What can I cook today?',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            // My Pantry button
            ElevatedButton.icon(
              icon: const Icon(Icons.kitchen),
              label: const Text('My Pantry'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PantryScreen()),
                );
              },
            ),

            const SizedBox(height: 15),

            // Find Recipes button
            ElevatedButton.icon(
              icon: const Icon(Icons.restaurant_menu),
              label: const Text('Find Recipes'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RecipeScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
