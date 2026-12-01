import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/recipe_api.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Network photo with placeholder while loading and a quiet fallback on error.
class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    required this.url,
    this.aspectRatio = 4 / 3,
    this.semanticLabel,
    this.dimmed = false,
  });

  final String? url;
  final double aspectRatio;
  final String? semanticLabel;

  /// Slight darkening used as the hover state on cards.
  final bool dimmed;

  static Widget _placeholder({bool failed = false}) => Container(
    color: AppColors.placeholder,
    alignment: Alignment.center,
    child: failed
        ? const Icon(
            Icons.restaurant_outlined,
            color: AppColors.muted,
            size: 28,
          )
        : null,
  );

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Decode at the displayed size instead of the full-resolution JPEG,
          // which keeps scrolling smooth on phones.
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final cacheWidth = constraints.maxWidth.isFinite
              ? (constraints.maxWidth * dpr).round()
              : null;
          return RepaintBoundary(
            child: ClipRRect(
              borderRadius: Radii.image12,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (url == null)
                    _placeholder(failed: true)
                  else
                    Image(
                      // Disk-cached, so each photo downloads once; decoded
                      // at the displayed size.
                      image: ResizeImage.resizeIfNeeded(
                        cacheWidth,
                        null,
                        CachedNetworkImageProvider(url),
                      ),
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                      semanticLabel: semanticLabel,
                      frameBuilder: (context, child, frame, sync) {
                        if (sync) return child;
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            _placeholder(),
                            AnimatedOpacity(
                              opacity: frame == null ? 0 : 1,
                              duration: const Duration(milliseconds: 120),
                              curve: Curves.easeOut,
                              child: child,
                            ),
                          ],
                        );
                      },
                      errorBuilder: (context, error, stack) =>
                          _placeholder(failed: true),
                    ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    color: dimmed
                        ? Colors.black.withValues(alpha: 0.08)
                        : Colors.transparent,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bookmark toggle. Reads and writes the shared saved state so every screen
/// stays in sync.
class SaveButton extends StatelessWidget {
  const SaveButton({
    super.key,
    required this.recipeId,
    required this.initiallySaved,
    this.onPhoto = false,
    this.recipeName,
  });

  final int recipeId;
  final bool initiallySaved;
  final String? recipeName;

  /// Drawn over a photo: solid white circle for contrast.
  final bool onPhoto;

  static Future<void> toggle(
    BuildContext context,
    int recipeId,
    bool saved,
  ) async {
    final state = AppScope.read(context);
    try {
      final now = await state.setSaved(recipeId, !saved);
      if (!context.mounted) return;
      showMessage(
        context,
        now ? 'Saved' : 'Removed from saved',
        actionLabel: 'Undo',
        onAction: () => state.setSaved(recipeId, !now).ignore(),
      );
    } catch (e) {
      if (!context.mounted) return;
      showMessage(context, errorMessage(e), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = AppScope.of(context)
        .isSaved(recipeId, fallback: initiallySaved);
    final icon = Icon(
      saved ? Icons.bookmark : Icons.bookmark_border,
      color: saved ? AppColors.accent : AppColors.ink,
      size: Sizes.icon,
    );
    final tooltip = saved ? 'Remove from saved' : 'Save';
    void onPressed() => toggle(context, recipeId, saved);

    if (!onPhoto) {
      return IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: icon,
        isSelected: saved,
      );
    }
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      isSelected: saved,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.background,
        hoverColor: AppColors.placeholder,
        minimumSize: const Size(40, 40),
        fixedSize: const Size(40, 40),
        shape: const CircleBorder(),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: icon,
    );
  }
}

/// "78% match", or "Ready to cook" when nothing is missing.
class MatchLine extends StatelessWidget {
  const MatchLine({super.key, required this.match});

  final RecipeMatch match;

  @override
  Widget build(BuildContext context) {
    if (match.totalIngredients == 0 || match.availableCount == 0) {
      return Text(
        '${match.totalIngredients} ingredients',
        style: AppType.meta,
        maxLines: 1,
      );
    }
    final accent = AppType.label.copyWith(color: AppColors.accent);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: match.hasEverything
                ? 'Ready to cook'
                : '${match.matchPercentage}% match',
            style: accent,
          ),
          TextSpan(
            text: ' · ${match.availableCount} of ${match.totalIngredients}',
            style: AppType.meta,
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

String missingText(List<String> missing, {int show = 2}) {
  if (missing.isEmpty) return '';
  final shown = missing.take(show).map((s) => s.toLowerCase()).join(', ');
  final rest = missing.length - show;
  return rest > 0 ? 'Missing $shown +$rest' : 'Missing $shown';
}

/// Grid tile: photo, cuisine, name, match and what's missing.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.showMissing = true,
    this.compact = false,
  });

  final RecipeSummary recipe;
  final VoidCallback onTap;
  final bool showMissing;

  /// Two-up phone grid: square photo, smaller name, no missing line.
  final bool compact;

  /// Height of everything below the photo, at text scale 1.
  static const double textExtent = 136;
  static const double compactTextExtent = 104;

  @override
  Widget build(BuildContext context) {
    final meta = recipeMeta(recipe.area, recipe.category);
    return Pressable(
      onTap: onTap,
      semanticLabel: recipe.name,
      builder: (context, hovered, focused) => FocusRing(
        visible: focused,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                RecipeImage(
                  url: recipe.imageUrl,
                  dimmed: hovered,
                  aspectRatio: compact ? 1 : 4 / 3,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: SaveButton(
                    recipeId: recipe.id,
                    initiallySaved: recipe.isSaved,
                    onPhoto: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            if (meta != null)
              Text(
                meta.toUpperCase(),
                style: AppType.overline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: Space.xs),
            Text(
              recipe.name,
              style: AppType.heading.copyWith(
                fontSize: compact ? 17 : null,
                decoration: hovered ? TextDecoration.underline : null,
                decorationColor: AppColors.hairline,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: Space.sm),
            MatchLine(match: recipe),
            if (showMissing &&
                !compact &&
                recipe.missingIngredients.isNotEmpty &&
                recipe.availableCount > 0) ...[
              const SizedBox(height: 2),
              Text(
                missingText(recipe.missingIngredients),
                style: AppType.meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Number of grid columns for a content width.
int gridColumns(double width) {
  if (width >= 1100) return 4;
  if (width >= 820) return 3;
  return 2;
}

/// Phones get a compact two-up grid.
bool _isCompact(double width) => width < 520;

SliverGridDelegate _gridDelegate(
  BuildContext context,
  double width, {
  bool showMissing = true,
}) {
  final columns = gridColumns(width);
  final compact = _isCompact(width);
  final gap = compact ? Space.lg : Space.xl;
  final tile = (width - gap * (columns - 1)) / columns;
  final scale = MediaQuery.textScalerOf(context).scale(1);
  final text = compact
      ? RecipeCard.compactTextExtent
      : RecipeCard.textExtent - (showMissing ? 0 : 22);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: gap,
    mainAxisSpacing: compact ? Space.xl : Space.xxl,
    mainAxisExtent: tile * (compact ? 1 : 3 / 4) + text * scale,
  );
}

/// Responsive grid of [RecipeCard]s.
class RecipeGrid extends StatelessWidget {
  const RecipeGrid({
    super.key,
    required this.recipes,
    required this.onOpen,
    this.showMissing = true,
  });

  final List<RecipeSummary> recipes;
  final ValueChanged<RecipeSummary> onOpen;
  final bool showMissing;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, c) => SliverGrid.builder(
        gridDelegate: _gridDelegate(
          context,
          c.crossAxisExtent,
          showMissing: showMissing,
        ),
        itemCount: recipes.length,
        itemBuilder: (context, i) => RecipeCard(
          recipe: recipes[i],
          showMissing: showMissing,
          compact: _isCompact(c.crossAxisExtent),
          onTap: () => onOpen(recipes[i]),
        ),
      ),
    );
  }
}

/// Skeleton version of [RecipeGrid].
class RecipeGridSkeleton extends StatelessWidget {
  const RecipeGridSkeleton({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, c) => SliverGrid.builder(
        gridDelegate: _gridDelegate(context, c.crossAxisExtent),
        itemCount: count,
        itemBuilder: (context, i) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: _isCompact(c.crossAxisExtent) ? 1 : 4 / 3,
              child: const SkeletonBox(
                height: double.infinity,
                radius: Radii.image,
              ),
            ),
            const SizedBox(height: Space.md),
            const FractionallySizedBox(
              widthFactor: 0.4,
              child: SkeletonBox(height: 12),
            ),
            const SizedBox(height: Space.sm),
            const FractionallySizedBox(
              widthFactor: 0.85,
              child: SkeletonBox(height: 20),
            ),
            const SizedBox(height: Space.md),
            const FractionallySizedBox(
              widthFactor: 0.55,
              child: SkeletonBox(height: 14),
            ),
          ],
        ),
      ),
    );
  }
}
