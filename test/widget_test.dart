import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/data/fake_recipe_api.dart';
import 'package:project/data/recipe_api.dart';
import 'package:project/main.dart';
import 'package:project/models/models.dart';
import 'package:project/screens/browse_screen.dart';
import 'package:project/state/app_state.dart';
import 'package:project/theme/app_theme.dart';
import 'package:project/widgets/common.dart';

/// Fails recommendations until [failures] runs out.
class FlakyApi extends FakeRecipeApi {
  FlakyApi({this.failures = 1});
  int failures;

  @override
  Future<List<RecipeSummary>> getRecommendations({int limit = 50}) {
    if (failures > 0) {
      failures--;
      throw const ApiException('The server had a problem.', statusCode: 500);
    }
    return super.getRecommendations(limit: limit);
  }
}

/// Records the offsets Browse asks for.
class CountingApi extends FakeRecipeApi {
  final offsets = <int>[];

  @override
  Future<RecipePage> getRecipes({
    String search = '',
    String? category,
    int limit = 30,
    int offset = 0,
  }) {
    offsets.add(offset);
    return super.getRecipes(
        search: search, category: category, limit: limit, offset: offset);
  }
}

Future<void> pumpApp(WidgetTester tester, RecipeApi api) async {
  await tester.pumpWidget(RecipeFinderApp(api: api));
  await tester.pumpAndSettle();
}

Future<void> goToTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('pantry: adds several comma-separated ingredients',
      (tester) async {
    await pumpApp(tester, FakeRecipeApi(pantry: const []));

    // Empty pantry: Cook now points to the pantry.
    expect(find.text('Your pantry is empty'), findsOneWidget);
    await tester.tap(find.text('Add ingredients'));
    await tester.pumpAndSettle();

    expect(find.text('Pantry'), findsWidgets);
    await tester.enterText(find.byKey(const Key('pantry-input')), 'Eggs, Rice');
    await tester.tap(find.byKey(const Key('pantry-add')));
    await tester.pumpAndSettle();

    expect(find.text('Eggs'), findsOneWidget);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.text('2 ingredients'), findsOneWidget);
    expect(find.text('Added 2 ingredients'), findsOneWidget);
  });

  testWidgets('pantry: rename and remove with undo', (tester) async {
    await pumpApp(tester, FakeRecipeApi(pantry: const ['Garlic']));
    await goToTab(tester, 'Pantry');

    await tester.tap(find.byTooltip('Rename Garlic'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Garlic cloves');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Garlic cloves'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Garlic cloves'));
    await tester.pumpAndSettle();
    expect(find.text('Your pantry is empty'), findsWidgets);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Garlic cloves'), findsOneWidget);
  });

  testWidgets('cook now: shows recommendations best first', (tester) async {
    final api = FakeRecipeApi();
    final expected = await api.getRecommendations();
    await pumpApp(tester, api);

    expect(find.text('Cook now'), findsWidgets);
    expect(find.text(expected.first.name), findsOneWidget);
    expect(
      find.text('${expected.length} recipes use your 8 ingredients'),
      findsOneWidget,
    );
    expect(find.textContaining('% match'), findsWidgets);
    expect(find.textContaining('Missing '), findsWidgets);
  });

  testWidgets('cook now: error state retries', (tester) async {
    await pumpApp(tester, FlakyApi());

    expect(find.text("Couldn't load recipes"), findsOneWidget);
    expect(find.text('The server had a problem.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load recipes"), findsNothing);
    expect(find.textContaining('% match'), findsWidgets);
  });

  testWidgets('detail: ingredients, steps, add missing to pantry',
      (tester) async {
    final api = FakeRecipeApi();
    final first = (await api.getRecommendations()).first;
    final detail = await api.getRecipe(first.id);
    await pumpApp(tester, api);

    await tester.tap(find.text(first.name));
    await tester.pumpAndSettle();

    expect(find.text(detail.name), findsOneWidget);
    expect(find.text('INGREDIENTS'), findsOneWidget);
    expect(
      find.text('You have ${detail.availableCount} of '
          '${detail.totalIngredients} ingredients'),
      findsOneWidget,
    );

    // Tick off the first step.
    final firstStep = find.text(detail.steps.first);
    await tester.ensureVisible(firstStep);
    await tester.tap(firstStep);
    await tester.pumpAndSettle();
    expect(find.text('1 of ${detail.steps.length} done'), findsOneWidget);

    // Add everything missing.
    final addAll = find.byKey(const Key('add-all-missing'));
    await tester.ensureVisible(addAll);
    await tester.tap(addAll);
    await tester.pumpAndSettle();
    expect(find.text('You have everything'), findsOneWidget);
    expect(find.byKey(const Key('add-all-missing')), findsNothing);

    // Step progress survives the refresh.
    expect(find.text('1 of ${detail.steps.length} done'), findsOneWidget);

    // Going back, the recipe is now ready to cook.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('READY TO COOK'), findsOneWidget);
  });

  testWidgets('save: toggled on detail shows in Saved, unsave updates',
      (tester) async {
    final api = FakeRecipeApi();
    final first = (await api.getRecommendations()).first;
    await pumpApp(tester, api);

    await goToTab(tester, 'Saved');
    expect(find.text('Nothing saved yet'), findsOneWidget);

    await goToTab(tester, 'Cook now');
    await tester.tap(find.text(first.name));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('detail-save')));
    await tester.pumpAndSettle();
    expect(find.descendant(
        of: find.byKey(const Key('detail-save')),
        matching: find.text('Saved')), findsOneWidget);
    expect(await api.getSaved(), hasLength(1));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await goToTab(tester, 'Saved');
    expect(find.text(first.name), findsOneWidget);

    // Unsave from the card's bookmark.
    await tester.tap(find.byTooltip('Remove from saved').first);
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(await api.getSaved(), isEmpty);
  });

  testWidgets('browse: search and load more', (tester) async {
    final api = CountingApi();
    await tester.pumpWidget(AppScope(
      state: AppState(api),
      child: MaterialApp(
        theme: buildAppTheme(),
        home: const AppPage(body: BrowseScreen(pageSize: 4)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('10 recipes'), findsOneWidget);
    expect(find.text('Beef'), findsOneWidget); // Category filter chip.

    // Scrolling near the end loads the next pages.
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    expect(api.offsets, containsAllInOrder([0, 4, 8]));
    expect(find.text('Load more'), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 10000));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pancakes');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('1 recipe'), findsOneWidget);
    expect(find.text('Pancakes'), findsOneWidget);
  });

  testWidgets('wide layout: side rail and two-column detail', (tester) async {
    useSize(tester, const Size(1400, 1000));
    final api = FakeRecipeApi();
    final first = (await api.getRecommendations()).first;
    await pumpApp(tester, api);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text(first.name));
    await tester.pumpAndSettle();

    final ingredients = tester.getTopLeft(find.text('INGREDIENTS'));
    final steps = tester.getTopLeft(find.text('STEPS'));
    expect(steps.dx, greaterThan(ingredients.dx + 300));
    expect((steps.dy - ingredients.dy).abs(), lessThan(4));
  });

  testWidgets('narrow layout: bottom navigation bar', (tester) async {
    useSize(tester, const Size(390, 844));
    await pumpApp(tester, FakeRecipeApi());
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });
}
