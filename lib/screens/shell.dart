import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'browse_screen.dart';
import 'home_screen.dart';
import 'pantry_screen.dart';
import 'saved_screen.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = [
  _Destination('Home', Icons.home_outlined, Icons.home),
  _Destination('Browse', Icons.search_outlined, Icons.search),
  _Destination('Saved', Icons.bookmark_border, Icons.bookmark),
  _Destination('Pantry', Icons.kitchen_outlined, Icons.kitchen),
];

/// Top-level navigation: bottom bar on phones, side rail from 840px.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final index = state.tab.index;
    void select(int i) => state.goTo(AppTab.values[i]);

    const pages = IndexedStackPages();
    final width = MediaQuery.sizeOf(context).width;

    if (width < Breakpoints.expanded) {
      return AppPage(
        body: SafeArea(bottom: false, child: pages),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: select,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
            ],
          ),
        ),
      );
    }

    final extended = width >= Breakpoints.large;
    return AppPage(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: select,
              extended: extended,
              labelType: extended ? NavigationRailLabelType.none : null,
              leading: Padding(
                padding: const EdgeInsets.only(
                  top: Space.xl,
                  bottom: Space.xl,
                  left: Space.xs,
                ),
                child: extended
                    ? const SizedBox(
                        width: 196,
                        child: Padding(
                          padding: EdgeInsets.only(left: Space.lg),
                          child: Text('Recipe Finder', style: AppType.heading),
                        ),
                      )
                    : const Icon(
                        Icons.restaurant_menu,
                        color: AppColors.accent,
                        semanticLabel: 'Recipe Finder',
                      ),
              ),
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: Text(d.label),
                    padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            const Expanded(child: pages),
          ],
        ),
      ),
    );
  }
}

/// Keeps every tab alive so scroll position and loaded data survive
/// switching tabs.
class IndexedStackPages extends StatelessWidget {
  const IndexedStackPages({super.key});

  @override
  Widget build(BuildContext context) {
    final index = AppScope.of(context).tab.index;
    return IndexedStack(
      index: index,
      children: [
        for (var i = 0; i < AppTab.values.length; i++)
          TickerMode(
            enabled: i == index,
            child: ExcludeFocus(
              excluding: i != index,
              child: switch (AppTab.values[i]) {
                AppTab.home => const HomeScreen(),
                AppTab.browse => const BrowseScreen(),
                AppTab.saved => const SavedScreen(),
                AppTab.pantry => const PantryScreen(),
              },
            ),
          ),
      ],
    );
  }
}
