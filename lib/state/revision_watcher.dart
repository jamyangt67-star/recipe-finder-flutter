import 'package:flutter/widgets.dart';

import 'app_state.dart';

/// Calls [onPantryChanged] / [onSavedChanged] when another screen changes
/// the pantry or saved recipes.
mixin RevisionWatcher<T extends StatefulWidget> on State<T> {
  int? _pantryRevision;
  int? _savedRevision;
  int? _browseRevision;

  void onPantryChanged() {}
  void onSavedChanged() {}
  void onBrowseRequested() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    final pantryChanged =
        _pantryRevision != null && _pantryRevision != state.pantryRevision;
    final savedChanged =
        _savedRevision != null && _savedRevision != state.savedRevision;
    final browseRequested =
        _browseRevision != null && _browseRevision != state.browseRevision;
    _browseRevision = state.browseRevision;
    _pantryRevision = state.pantryRevision;
    _savedRevision = state.savedRevision;
    if (pantryChanged) onPantryChanged();
    if (savedChanged) onSavedChanged();
    if (browseRequested) onBrowseRequested();
  }
}
