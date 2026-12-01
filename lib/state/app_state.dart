import 'package:flutter/widgets.dart';

import '../data/recipe_api.dart';

enum AppTab { forYou, browse, saved, pantry }

/// Small shared state: the API, the selected tab, saved flags that must stay
/// in sync across screens, and revision counters screens watch to reload.
class AppState extends ChangeNotifier {
  AppState(this.api);

  final RecipeApi api;

  AppTab _tab = AppTab.forYou;
  AppTab get tab => _tab;

  void goTo(AppTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  /// Bumped after every pantry change; screens showing match data reload.
  int _pantryRevision = 0;
  int get pantryRevision => _pantryRevision;

  void pantryChanged() {
    _pantryRevision++;
    notifyListeners();
  }

  /// Bumped after every save/unsave; the Saved screen reloads.
  int _savedRevision = 0;
  int get savedRevision => _savedRevision;

  /// Saved flags changed locally, overriding what a screen loaded earlier.
  final Map<int, bool> _saved = {};

  bool isSaved(int recipeId, {required bool fallback}) =>
      _saved[recipeId] ?? fallback;

  /// Optimistically flips the saved flag; reverts and rethrows on failure.
  Future<bool> setSaved(int recipeId, bool saved) async {
    final previous = _saved[recipeId];
    _saved[recipeId] = saved;
    notifyListeners();
    try {
      final result = await api.setSaved(recipeId, saved);
      _saved[recipeId] = result;
      _savedRevision++;
      notifyListeners();
      return result;
    } catch (_) {
      if (previous == null) {
        _saved.remove(recipeId);
      } else {
        _saved[recipeId] = previous;
      }
      notifyListeners();
      rethrow;
    }
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  /// Reads the state and rebuilds the caller when it changes.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Reads the state without subscribing (for callbacks and initState).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
