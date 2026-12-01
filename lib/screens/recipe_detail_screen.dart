import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/recipe_api.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../state/revision_watcher.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/recipe_widgets.dart';

/// Full recipe: photo, have-vs-missing, ingredients, steps to tick off.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId, this.preview});

  final int recipeId;

  /// Shown while the full recipe loads.
  final RecipeSummary? preview;

  static Future<void> open(BuildContext context, RecipeSummary recipe) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RecipeDetailScreen(recipeId: recipe.id, preview: recipe),
      ),
    );
  }

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with RevisionWatcher<RecipeDetailScreen> {
  RecipeDetail? _recipe;
  Object? _error;
  bool _refreshing = false;

  final Set<String> _adding = {};
  bool _addingAll = false;
  final Set<int> _doneSteps = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void onPantryChanged() => _load(quiet: true);

  Future<void> _load({bool quiet = false}) async {
    setState(() {
      _refreshing = quiet && _recipe != null;
      _error = null;
    });
    try {
      final recipe = await AppScope.read(context).api
          .getRecipe(widget.recipeId);
      if (!mounted) return;
      setState(() {
        _recipe = recipe;
        _refreshing = false;
        _adding.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _refreshing = false;
        _adding.clear();
      });
      if (_recipe != null) {
        showMessage(
          context,
          "Couldn't refresh: ${errorMessage(e)}",
          isError: true,
        );
      }
    }
  }

  /// Adds names to the pantry; already-present ones count as success.
  Future<int> _addToPantry(Iterable<String> names) async {
    final api = AppScope.read(context).api;
    var added = 0;
    Object? failure;
    for (final name in names) {
      try {
        await api.addIngredient(name);
        added++;
      } on ApiException catch (e) {
        if (e.isConflict) {
          added++;
        } else {
          failure ??= e;
        }
      } catch (e) {
        failure ??= e;
      }
    }
    if (!mounted) return added;
    if (added > 0) AppScope.read(context).pantryChanged();
    if (failure != null) {
      showMessage(context, errorMessage(failure), isError: true);
    }
    return added;
  }

  Future<void> _addOne(String name) async {
    setState(() => _adding.add(name));
    final added = await _addToPantry([name]);
    if (!mounted) return;
    if (added == 0) setState(() => _adding.remove(name));
    if (added > 0) {
      showMessage(context, 'Added ${_capitalize(name)} to your pantry');
    }
  }

  Future<void> _addAllMissing() async {
    final recipe = _recipe;
    if (recipe == null || recipe.missingIngredients.isEmpty) return;
    setState(() => _addingAll = true);
    final added = await _addToPantry(recipe.missingIngredients);
    if (!mounted) return;
    setState(() => _addingAll = false);
    if (added > 0) {
      showMessage(
        context,
        'Added $added ${added == 1 ? 'ingredient' : 'ingredients'} to your pantry',
      );
    }
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    var ok = false;
    if (uri != null) {
      try {
        ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && mounted) {
      showMessage(context, "Couldn't open the link", isError: true);
    }
  }

  void _toggleStep(int index) => setState(() {
    if (!_doneSteps.remove(index)) _doneSteps.add(index);
  });

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    final preview = widget.preview;
    final saved = AppScope.of(context).isSaved(
      widget.recipeId,
      fallback: recipe?.isSaved ?? preview?.isSaved ?? false,
    );

    return AppPage(
      appBar: AppBar(
        leading: const BackButton(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2),
          child: _refreshing
              ? const LinearProgressIndicator(minHeight: 2)
              : const SizedBox(height: 2),
        ),
        actions: [
          if (recipe != null || preview != null)
            Padding(
              padding: const EdgeInsets.only(right: Space.sm),
              child: TextButton.icon(
                key: const Key('detail-save'),
                onPressed: () =>
                    SaveButton.toggle(context, widget.recipeId, saved),
                icon: Icon(
                  saved ? Icons.bookmark : Icons.bookmark_border,
                  size: Sizes.icon,
                  color: saved ? AppColors.accent : AppColors.ink,
                ),
                label: Text(saved ? 'Saved' : 'Save'),
              ),
            ),
        ],
      ),
      body: _body(recipe, preview),
    );
  }

  Widget _body(RecipeDetail? recipe, RecipeSummary? preview) {
    if (recipe == null && _error != null) {
      return ErrorState(
        title: "Couldn't load this recipe",
        message: errorMessage(_error!),
        onRetry: _load,
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= Breakpoints.expanded;

        final image = RecipeImage(
          url: recipe?.imageUrl ?? preview?.imageUrl,
          semanticLabel: recipe?.name ?? preview?.name,
        );
        final title = _TitleBlock(
          name: recipe?.name ?? preview?.name ?? '',
          meta: recipeMeta(
            recipe?.area ?? preview?.area,
            recipe?.category ?? preview?.category,
          ),
          tags: recipe?.tags ?? const [],
        );
        final summary = recipe == null
            ? const _SummarySkeleton()
            : _HaveSummary(
                recipe: recipe,
                adding: _addingAll,
                onAddAll: _addAllMissing,
              );
        final links = recipe == null ? null : _links(recipe);
        final ingredients = recipe == null
            ? const _ListSkeleton(rows: 6)
            : _Ingredients(
                recipe: recipe,
                adding: _addingAll
                    ? recipe.missingIngredients.toSet()
                    : _adding,
                onAdd: _addOne,
              );
        final steps = recipe == null
            ? const _ListSkeleton(rows: 4, tall: true)
            : _Steps(
                steps: recipe.steps,
                done: _doneSteps,
                onToggle: _toggleStep,
                onReset: () => setState(_doneSteps.clear),
                sourceUrl: recipe.sourceUrl,
                onOpenSource: _openLink,
              );

        final Widget content;
        if (wide) {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: image),
                  const SizedBox(width: Space.section),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: Space.sm),
                        title,
                        const SizedBox(height: Space.xxl),
                        summary,
                        if (links != null) ...[
                          const SizedBox(height: Space.xl),
                          links,
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.page),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 360, child: ingredients),
                  const SizedBox(width: Space.page),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: Sizes.readingMax,
                        ),
                        child: steps,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        } else {
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image,
              const SizedBox(height: Space.xl),
              title,
              const SizedBox(height: Space.xl),
              summary,
              if (links != null) ...[const SizedBox(height: Space.lg), links],
              const SizedBox(height: Space.section),
              ingredients,
              const SizedBox(height: Space.section),
              steps,
            ],
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: Space.sm, bottom: Space.page),
          child: ContentWidth(
            maxWidth: wide ? Sizes.contentMax : Sizes.readingMax,
            child: content,
          ),
        );
      },
    );
  }

  Widget? _links(RecipeDetail recipe) {
    final video = recipe.youtubeUrl;
    final source = recipe.sourceUrl;
    if (video == null && source == null) return null;
    return Wrap(
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        if (video != null)
          OutlinedButton.icon(
            onPressed: () => _openLink(video),
            icon: const Icon(Icons.play_circle_outline, size: Sizes.icon),
            label: const Text('Watch video'),
          ),
        if (source != null)
          OutlinedButton.icon(
            onPressed: () => _openLink(source),
            icon: const Icon(Icons.open_in_new, size: Sizes.icon),
            label: const Text('Original recipe'),
          ),
      ],
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _TitleBlock extends StatelessWidget {
  const _TitleBlock({required this.name, this.meta, this.tags = const []});

  final String name;
  final String? meta;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (meta != null) ...[
          Text(meta!.toUpperCase(), style: AppType.overline),
          const SizedBox(height: Space.sm),
        ],
        Semantics(header: true, child: Text(name, style: AppType.title)),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          Text(tags.join('  ·  '), style: AppType.meta),
        ],
      ],
    );
  }
}

/// "You have 7 of 9 ingredients" with a slim bar and the add-missing action.
class _HaveSummary extends StatelessWidget {
  const _HaveSummary({
    required this.recipe,
    required this.adding,
    required this.onAddAll,
  });

  final RecipeDetail recipe;
  final bool adding;
  final VoidCallback onAddAll;

  @override
  Widget build(BuildContext context) {
    final total = recipe.totalIngredients;
    if (total == 0) return const SizedBox.shrink();
    final missing = recipe.missingIngredients;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                recipe.hasEverything
                    ? 'You have everything'
                    : 'You have ${recipe.availableCount} of $total ingredients',
                style: AppType.body.copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              '${recipe.matchPercentage}%',
              style: AppType.label.copyWith(color: AppColors.accent),
            ),
          ],
        ),
        const SizedBox(height: Space.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: (recipe.matchPercentage / 100).clamp(0, 1).toDouble(),
            minHeight: 4,
            semanticsLabel: 'Pantry match',
            semanticsValue: '${recipe.matchPercentage}%',
          ),
        ),
        if (missing.isNotEmpty) ...[
          const SizedBox(height: Space.md),
          Text('Missing: ${missing.join(', ')}', style: AppType.meta),
          const SizedBox(height: Space.lg),
          FilledButton.icon(
            key: const Key('add-all-missing'),
            onPressed: adding ? null : onAddAll,
            icon: adding
                ? const InlineSpinner(color: AppColors.muted)
                : const Icon(Icons.add, size: Sizes.icon),
            label: Text(
              missing.length == 1
                  ? 'Add missing item to pantry'
                  : 'Add ${missing.length} missing to pantry',
            ),
          ),
        ],
      ],
    );
  }
}

class _Ingredients extends StatelessWidget {
  const _Ingredients({
    required this.recipe,
    required this.adding,
    required this.onAdd,
  });

  final RecipeDetail recipe;
  final Set<String> adding;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    final items = recipe.ingredients;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          'Ingredients',
          trailing: Text('${items.length}', style: AppType.meta),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.md),
            child: Text('No ingredients listed.', style: AppType.meta),
          ),
        for (final item in items)
          _IngredientRow(
            item: item,
            adding: adding.contains(item.name),
            onAdd: () => onAdd(item.name),
          ),
      ],
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    required this.item,
    required this.adding,
    required this.onAdd,
  });

  final RecipeIngredient item;
  final bool adding;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final name = _capitalize(item.name);
    final (IconData icon, Color color, String state) = item.inPantry
        ? (Icons.check_circle, AppColors.accent, 'In pantry')
        : item.staple
        ? (Icons.remove_circle_outline, AppColors.muted, 'Staple')
        : (Icons.radio_button_unchecked, AppColors.muted, 'Missing');

    Widget trailing;
    if (item.inPantry) {
      trailing = const SizedBox(width: Sizes.control);
    } else if (item.staple) {
      trailing = ConstrainedBox(
        constraints: const BoxConstraints(minWidth: Sizes.control),
        child: const Text(
          'STAPLE',
          style: AppType.overline,
          textAlign: TextAlign.center,
        ),
      );
    } else if (adding) {
      trailing = const SizedBox(
        width: Sizes.control,
        child: Center(child: InlineSpinner()),
      );
    } else {
      trailing = IconButton(
        tooltip: 'Add $name to pantry',
        onPressed: onAdd,
        icon: const Icon(Icons.add),
      );
    }

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Icon(icon, size: Sizes.icon, color: color, semanticLabel: state),
            const SizedBox(width: Space.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppType.body.copyWith(height: 1.35)),
                    if (item.measure != null)
                      Text(item.measure!, style: AppType.meta),
                  ],
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({
    required this.steps,
    required this.done,
    required this.onToggle,
    required this.onReset,
    required this.onOpenSource,
    this.sourceUrl,
  });

  final List<String> steps;
  final Set<int> done;
  final ValueChanged<int> onToggle;
  final VoidCallback onReset;
  final String? sourceUrl;
  final ValueChanged<String> onOpenSource;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(
          'Steps',
          trailing: done.isEmpty
              ? Text('${steps.length}', style: AppType.meta)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${done.length} of ${steps.length} done',
                      style: AppType.meta,
                    ),
                    const SizedBox(width: Space.xs),
                    TextButton(onPressed: onReset, child: const Text('Reset')),
                  ],
                ),
        ),
        if (steps.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Row(
              children: [
                const Text('No steps listed.', style: AppType.meta),
                if (sourceUrl != null)
                  TextButton(
                    onPressed: () => onOpenSource(sourceUrl!),
                    child: const Text('See original recipe'),
                  ),
              ],
            ),
          ),
        for (var i = 0; i < steps.length; i++)
          _StepRow(
            index: i,
            text: steps[i],
            done: done.contains(i),
            onTap: () => onToggle(i),
          ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.index,
    required this.text,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: done,
      child: Pressable(
        onTap: onTap,
        semanticLabel: 'Step ${index + 1}',
        builder: (context, hovered, focused) => FocusRing(
          visible: focused,
          radius: Radii.control,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppColors.accent : AppColors.background,
                    border: Border.all(
                      color: done
                          ? AppColors.accent
                          : hovered
                          ? AppColors.ink
                          : AppColors.hairline,
                    ),
                  ),
                  child: done
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : Text(
                          '${index + 1}',
                          style: AppType.overline.copyWith(
                            color: AppColors.ink,
                            letterSpacing: 0,
                          ),
                        ),
                ),
                const SizedBox(width: Space.lg),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 150),
                    style: AppType.body.copyWith(
                      color: done ? AppColors.muted : AppColors.ink,
                    ),
                    child: Text(text),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 220, height: 18),
        SizedBox(height: Space.md),
        SkeletonBox(height: 4),
        SizedBox(height: Space.lg),
        SkeletonBox(width: 200, height: Sizes.control),
      ],
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton({required this.rows, this.tall = false});

  final int rows;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(width: 90, height: 12),
        const SizedBox(height: Space.lg),
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: SkeletonBox(height: tall ? 48 : 20),
          ),
      ],
    );
  }
}
