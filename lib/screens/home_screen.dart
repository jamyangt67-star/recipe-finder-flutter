import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/recipe_api.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../state/revision_watcher.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/recipe_widgets.dart';
import 'recipe_detail_screen.dart';

/// Home: a featured pick, what you can cook now, categories, a daily
/// discovery row and your saved recipes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.now});

  /// Overrides the clock (tests).
  final DateTime Function()? now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  const _HomeData({
    required this.recommendations,
    required this.pantryCount,
    required this.saved,
    required this.categories,
    required this.discover,
  });

  final List<RecipeSummary> recommendations;
  final int pantryCount;
  final List<RecipeSummary> saved;
  final List<String> categories;
  final List<RecipeSummary> discover;
}

class _HomeScreenState extends State<HomeScreen>
    with RevisionWatcher<HomeScreen> {
  _HomeData? _data;
  Object? _error;
  bool _loading = true;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void onPantryChanged() => _load(quiet: true);

  @override
  void onSavedChanged() => _load(quiet: true);

  /// Optional sections fall back to empty instead of failing the screen.
  Future<T> _optional<T>(Future<T> future, T fallback) =>
      future.catchError((Object _) => fallback);

  Future<List<RecipeSummary>> _discover(RecipeApi api) async {
    // A different slice of the catalogue each day.
    final first = await api.getRecipes(limit: 1);
    if (first.total <= 1) return first.items;
    const count = 10;
    final day = _now.difference(DateTime(2024)).inDays;
    final offset = (day * 37) % math.max<int>(first.total - count, 1);
    final page = await api.getRecipes(limit: count, offset: offset);
    return page.items;
  }

  Future<void> _load({bool quiet = false}) async {
    final api = AppScope.read(context).api;
    setState(() {
      _loading = !quiet || _data == null;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        api.getRecommendations(limit: 50),
        api.getIngredients(),
        _optional(api.getSaved(), const <RecipeSummary>[]),
        _optional(api.getCategories(), const <String>[]),
        _optional(_discover(api), const <RecipeSummary>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _data = _HomeData(
          recommendations: results[0] as List<RecipeSummary>,
          pantryCount: (results[1] as List).length,
          saved: results[2] as List<RecipeSummary>,
          categories: results[3] as List<String>,
          discover: results[4] as List<RecipeSummary>,
        );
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

  String _greeting() {
    final now = _now;
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final h = now.hour;
    final part = h < 5
        ? 'Good evening'
        : h < 12
        ? 'Good morning'
        : h < 17
        ? 'Good afternoon'
        : 'Good evening';
    return '${days[now.weekday - 1]} · $part';
  }

  void _open(RecipeSummary r) => RecipeDetailScreen.open(context, r);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final data = _data;

    final slivers = <Widget>[
      SliverContentWidth(
        sliver: SliverToBoxAdapter(
          child: _Header(
            greeting: _greeting(),
            onSearch: () => state.openBrowse(focusSearch: true),
          ),
        ),
      ),
    ];

    if (_loading && data == null) {
      slivers.add(
        const SliverContentWidth(
          sliver: SliverToBoxAdapter(child: _HomeSkeleton()),
        ),
      );
    } else if (_error != null && data == null) {
      slivers.add(
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            title: "Couldn't load recipes",
            message: errorMessage(_error!),
            onRetry: _load,
          ),
        ),
      );
    } else if (data != null) {
      slivers.addAll(_sections(data, state));
    }

    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: Space.page)));

    return RefreshIndicator(
      onRefresh: () => _load(quiet: true),
      child: CustomScrollView(
        scrollCacheExtent: kPreloadExtent,
        slivers: slivers,
      ),
    );
  }

  List<Widget> _sections(_HomeData data, AppState state) {
    // Rank by how much of the pantry a recipe really uses, so a two-item
    // recipe at 50% doesn't beat a full dish that uses four of your items.
    int score(RecipeSummary r) =>
        r.matchPercentage +
        15 * math.min<int>(r.availableCount, 5) +
        (r.totalIngredients >= 5 ? 20 : 0);
    final recs = [...data.recommendations]
      ..sort((a, b) => score(b).compareTo(score(a)));
    final fromPantry = recs.isNotEmpty;
    final hero = fromPantry
        ? recs.first
        : (data.discover.isNotEmpty ? data.discover.first : null);

    final rest = recs.where((r) => r.id != hero?.id).toList();
    var cookNow = rest.where((r) => r.hasEverything).toList();
    var cookNowTitle = 'Ready to cook';
    if (cookNow.length < 2) {
      cookNow = rest.where((r) => r.missingIngredients.length <= 2).toList();
      cookNowTitle = 'Almost there';
    }
    final discover = data.discover.where((r) => r.id != hero?.id).toList();

    Widget gap(double h) => SliverToBoxAdapter(child: SizedBox(height: h));

    return [
      if (data.pantryCount == 0)
        SliverContentWidth(
          sliver: SliverToBoxAdapter(
            child: _PantryPrompt(onAdd: () => state.goTo(AppTab.pantry)),
          ),
        ),
      if (hero != null)
        SliverContentWidth(
          sliver: SliverToBoxAdapter(
            child: _Hero(
              recipe: hero,
              label: fromPantry ? "Tonight's pick" : "Today's discovery",
              onOpen: () => _open(hero),
            ),
          ),
        ),
      if (cookNow.isNotEmpty) ...[
        gap(Space.xxl + Space.sm),
        SliverToBoxAdapter(
          child: _Carousel(
            title: cookNowTitle,
            recipes: cookNow.take(12).toList(),
            onOpen: _open,
          ),
        ),
      ],
      if (data.categories.isNotEmpty) ...[
        gap(Space.xxl + Space.sm),
        SliverToBoxAdapter(
          child: _Categories(
            categories: data.categories,
            onSelect: (c) => state.openBrowse(category: c),
          ),
        ),
      ],
      if (discover.isNotEmpty) ...[
        gap(Space.xxl + Space.sm),
        SliverToBoxAdapter(
          child: _Carousel(
            title: 'Something new',
            recipes: discover,
            onOpen: _open,
            action: TextButton(
              onPressed: () => state.openBrowse(),
              child: const Text('Browse all'),
            ),
          ),
        ),
      ],
      if (data.saved.isNotEmpty) ...[
        gap(Space.xxl + Space.sm),
        SliverToBoxAdapter(
          child: _Carousel(
            title: 'Saved',
            recipes: data.saved.take(12).toList(),
            onOpen: _open,
            action: TextButton(
              onPressed: () => state.goTo(AppTab.saved),
              child: const Text('See all'),
            ),
          ),
        ),
      ],
      if (data.pantryCount > 0) ...[
        gap(Space.xxl + Space.sm),
        SliverContentWidth(
          sliver: SliverToBoxAdapter(
            child: _PantryLine(
              count: data.pantryCount,
              onEdit: () => state.goTo(AppTab.pantry),
            ),
          ),
        ),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Sections
// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.greeting, required this.onSearch});

  final String greeting;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xxl, bottom: Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(greeting.toUpperCase(), style: AppType.overline),
          const SizedBox(height: Space.sm),
          Semantics(
            header: true,
            child: const Text("What's cooking today?", style: AppType.title),
          ),
          const SizedBox(height: Space.xl),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Sizes.readingMax),
            child: _SearchEntry(onTap: onSearch),
          ),
        ],
      ),
    );
  }
}

/// Looks like a search field; opens Browse with the real field focused.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search recipes or ingredients',
      excludeSemantics: true,
      child: Material(
        color: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: Radii.control8,
          side: BorderSide(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            height: Sizes.control,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: Space.lg),
              child: Row(
                children: [
                  Icon(Icons.search, size: Sizes.icon, color: AppColors.muted),
                  SizedBox(width: Space.md),
                  Expanded(
                    child: Text(
                      'Search recipes or ingredients',
                      style: TextStyle(
                        fontFamily: AppType.sans,
                        fontSize: 16,
                        color: AppColors.muted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The featured recipe: large photo, name, match and one primary action.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.recipe,
    required this.label,
    required this.onOpen,
  });

  final RecipeSummary recipe;
  final String label;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final meta = recipeMeta(recipe.area, recipe.category);
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.medium;

    Widget photo(bool hovered) => Stack(
      children: [
        RecipeImage(
          url: recipe.imageUrl,
          aspectRatio: wide ? 4 / 3 : 16 / 11,
          semanticLabel: recipe.name,
          dimmed: hovered,
        ),
        Positioned(
          top: Space.sm,
          right: Space.sm,
          child: SaveButton(
            recipeId: recipe.id,
            initiallySaved: recipe.isSaved,
            onPhoto: true,
          ),
        ),
      ],
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: AppType.overline.copyWith(color: AppColors.accent),
        ),
        const SizedBox(height: Space.md),
        Text(
          recipe.name,
          key: const Key('home-hero-name'),
          style: AppType.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (meta != null) ...[
          const SizedBox(height: Space.sm),
          Text(meta, style: AppType.meta),
        ],
        const SizedBox(height: Space.lg),
        MatchLine(match: recipe),
        if (recipe.missingIngredients.isNotEmpty &&
            recipe.availableCount > 0) ...[
          const SizedBox(height: 2),
          Text(
            missingText(recipe.missingIngredients, show: 3),
            style: AppType.meta,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: Space.xl),
        FilledButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.arrow_forward, size: Sizes.icon),
          iconAlignment: IconAlignment.end,
          label: const Text('View recipe'),
        ),
      ],
    );

    return Pressable(
      onTap: onOpen,
      semanticLabel: recipe.name,
      builder: (context, hovered, focused) => FocusRing(
        visible: focused,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(flex: 3, child: photo(hovered)),
                  const SizedBox(width: Space.xxl),
                  Expanded(flex: 2, child: text),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  photo(hovered),
                  const SizedBox(height: Space.xl),
                  text,
                ],
              ),
      ),
    );
  }
}

/// Horizontal list of recipe cards, aligned with the page content.
class _Carousel extends StatelessWidget {
  const _Carousel({
    required this.title,
    required this.recipes,
    required this.onOpen,
    this.action,
  });

  final String title;
  final List<RecipeSummary> recipes;
  final ValueChanged<RecipeSummary> onOpen;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = _contentSide(c.maxWidth);
        final cardWidth = c.maxWidth >= Breakpoints.medium ? 280.0 : 232.0;
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final height = cardWidth * 3 / 4 + (RecipeCard.textExtent - 22) * scale;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: side),
              child: SectionLabel(title, trailing: action),
            ),
            const SizedBox(height: Space.sm),
            SizedBox(
              height: height,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                scrollCacheExtent: kPreloadExtent,
                padding: EdgeInsets.symmetric(horizontal: side),
                itemCount: recipes.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.lg),
                itemBuilder: (context, i) => SizedBox(
                  width: cardWidth,
                  child: RecipeCard(
                    recipe: recipes[i],
                    showMissing: false,
                    onTap: () => onOpen(recipes[i]),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Category tiles with TheMealDB's illustrations.
class _Categories extends StatelessWidget {
  const _Categories({required this.categories, required this.onSelect});

  final List<String> categories;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = _contentSide(c.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: side),
              child: const SectionLabel('Explore'),
            ),
            const SizedBox(height: Space.sm),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                scrollCacheExtent: kPreloadExtent,
                padding: EdgeInsets.symmetric(horizontal: side),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
                itemBuilder: (context, i) => _CategoryTile(
                  name: categories[i],
                  onTap: () => onSelect(categories[i]),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url =
        'https://www.themealdb.com/images/category/${name.toLowerCase()}.png';
    return Pressable(
      onTap: onTap,
      semanticLabel: name,
      builder: (context, hovered, focused) => FocusRing(
        visible: focused,
        child: SizedBox(
          width: 88,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(Space.sm),
                decoration: BoxDecoration(
                  color: hovered ? AppColors.placeholder : Colors.transparent,
                  borderRadius: Radii.image12,
                ),
                child: Image(
                  image: ResizeImage(
                    CachedNetworkImageProvider(url),
                    width: 160,
                  ),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.restaurant_outlined,
                    color: AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(height: Space.sm),
              Text(
                name,
                style: AppType.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PantryPrompt extends StatelessWidget {
  const _PantryPrompt({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.section),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Start with your pantry', style: AppType.heading),
          const SizedBox(height: Space.xs),
          const Text(
            'Add what you have and we’ll suggest what to cook.',
            style: AppType.meta,
          ),
          const SizedBox(height: Space.lg),
          FilledButton(onPressed: onAdd, child: const Text('Add ingredients')),
        ],
      ),
    );
  }
}

class _PantryLine extends StatelessWidget {
  const _PantryLine({required this.count, required this.onEdit});

  final int count;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(),
        const SizedBox(height: Space.sm),
        Row(
          children: [
            const Icon(
              Icons.kitchen_outlined,
              size: Sizes.icon,
              color: AppColors.muted,
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(
                'Suggestions use the $count '
                '${count == 1 ? 'ingredient' : 'ingredients'} in your pantry',
                style: AppType.meta,
              ),
            ),
            TextButton(onPressed: onEdit, child: const Text('Edit pantry')),
          ],
        ),
      ],
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 11,
          child: SkeletonBox(height: double.infinity, radius: Radii.image),
        ),
        SizedBox(height: Space.xl),
        SkeletonBox(width: 100, height: 12),
        SizedBox(height: Space.md),
        SkeletonBox(width: 240, height: 28),
        SizedBox(height: Space.lg),
        SkeletonBox(width: 160, height: 14),
      ],
    );
  }
}

/// Left/right inset that lines full-bleed rows up with [SliverContentWidth].
double _contentSide(double width) {
  final gutter = Breakpoints.gutter(width);
  return ((width - Sizes.contentMax) / 2).clamp(gutter, double.infinity);
}
