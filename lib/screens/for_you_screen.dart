import 'package:flutter/material.dart';

import '../data/recipe_api.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../state/revision_watcher.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/recipe_widgets.dart';
import 'recipe_detail_screen.dart';

/// Recipes ranked by how much of each the pantry already covers.
class ForYouScreen extends StatefulWidget {
  const ForYouScreen({super.key});

  @override
  State<ForYouScreen> createState() => _ForYouScreenState();
}

class _ForYouScreenState extends State<ForYouScreen>
    with RevisionWatcher<ForYouScreen> {
  List<RecipeSummary>? _recipes;
  int _pantryCount = 0;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void onPantryChanged() => _load(quiet: true);

  Future<void> _load({bool quiet = false}) async {
    final api = AppScope.read(context).api;
    setState(() {
      _loading = !quiet || _recipes == null;
      _error = null;
    });
    try {
      final results = await Future.wait([
        api.getRecommendations(limit: 50),
        api.getIngredients(),
      ]);
      if (!mounted) return;
      setState(() {
        _recipes = results[0] as List<RecipeSummary>;
        _pantryCount = (results[1] as List).length;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipes = _recipes;
    final ready = recipes?.where((r) => r.hasEverything).toList() ?? const [];
    final rest = recipes?.where((r) => !r.hasEverything).toList() ?? const [];

    String? summary;
    if (!_loading && _error == null && recipes != null && recipes.isNotEmpty) {
      summary = '${recipes.length} ${recipes.length == 1 ? 'recipe' : 'recipes'}'
          ' use your $_pantryCount ${_pantryCount == 1 ? 'ingredient' : 'ingredients'}';
    }

    final slivers = <Widget>[
      SliverContentWidth(
        sliver: SliverToBoxAdapter(
          child: ScreenHeader(title: 'Cook now', summary: summary),
        ),
      ),
    ];

    if (_loading && recipes == null) {
      slivers.add(const SliverContentWidth(sliver: RecipeGridSkeleton()));
    } else if (_error != null && recipes == null) {
      slivers.add(SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorState(
          title: "Couldn't load recipes",
          message: errorMessage(_error!),
          onRetry: _load,
        ),
      ));
    } else if (recipes == null || recipes.isEmpty) {
      final state = AppScope.read(context);
      slivers.add(SliverFillRemaining(
        hasScrollBody: false,
        child: _pantryCount == 0
            ? EmptyState(
                icon: Icons.kitchen_outlined,
                title: 'Your pantry is empty',
                message: 'Add what you have and see what you can cook.',
                action: FilledButton(
                  onPressed: () => state.goTo(AppTab.pantry),
                  child: const Text('Add ingredients'),
                ),
              )
            : EmptyState(
                icon: Icons.search_off_outlined,
                title: 'No matches yet',
                message: 'Add a few basics like eggs, onion or rice.',
                action: FilledButton(
                  onPressed: () => state.goTo(AppTab.pantry),
                  child: const Text('Open pantry'),
                ),
              ),
      ));
    } else {
      void open(RecipeSummary r) => RecipeDetailScreen.open(context, r);
      if (ready.isNotEmpty) {
        slivers
          ..add(const SliverContentWidth(
            sliver: SliverToBoxAdapter(child: SectionLabel('Ready to cook')),
            bottom: Space.lg,
          ))
          ..add(SliverContentWidth(
            sliver: RecipeGrid(recipes: ready, onOpen: open),
            bottom: Space.section,
          ));
      }
      if (rest.isNotEmpty) {
        if (ready.isNotEmpty) {
          slivers.add(const SliverContentWidth(
            sliver: SliverToBoxAdapter(child: SectionLabel('A few items short')),
            bottom: Space.lg,
          ));
        }
        slivers.add(SliverContentWidth(
          sliver: RecipeGrid(recipes: rest, onOpen: open),
        ));
      }
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: Space.page)));
    }

    return RefreshIndicator(
      onRefresh: () => _load(quiet: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}
