import 'package:flutter/material.dart';

import 'data/fake_recipe_api.dart';
import 'data/http_recipe_api.dart';
import 'data/recipe_api.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://recipe-finder-backend-seven.vercel.app',
);
const _apiKey = String.fromEnvironment('API_KEY');
const _useFakeApi = bool.fromEnvironment('USE_FAKE_API');

void main() {
  final RecipeApi api = _useFakeApi
      ? FakeRecipeApi(latency: const Duration(milliseconds: 400))
      : HttpRecipeApi(baseUrl: _apiUrl, apiKey: _apiKey);
  runApp(RecipeFinderApp(api: api));
}

class RecipeFinderApp extends StatefulWidget {
  const RecipeFinderApp({super.key, required this.api});

  final RecipeApi api;

  @override
  State<RecipeFinderApp> createState() => _RecipeFinderAppState();
}

class _RecipeFinderAppState extends State<RecipeFinderApp> {
  late final AppState _state = AppState(widget.api);

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Recipe Finder',
        theme: buildAppTheme(),
        scrollBehavior: const AppScrollBehavior(),
        home: const AppShell(),
      ),
    );
  }
}
