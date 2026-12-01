# Recipe Finder

Cook from what is in your pantry. Flutter client for the Recipe Finder
Express backend (recipes imported from TheMealDB).

## Run

```sh
# Against the hosted backend (https://recipe-finder-backend-seven.vercel.app)
flutter run --dart-define=API_KEY=your-key

# Or keep the key in dart_defines.json (gitignored; see dart_defines.example.json)
flutter run --dart-define-from-file=dart_defines.json

# Against a backend running on this machine (Android emulator: use 10.0.2.2)
flutter run --dart-define=API_KEY=your-key --dart-define=API_URL=http://localhost:3001

# Without a backend: in-memory fake with sample TheMealDB recipes
flutter run -d chrome --dart-define=USE_FAKE_API=true
```

## Check

```sh
flutter analyze
flutter test
flutter build apk
```

## Structure

- `lib/theme/app_theme.dart` — all design tokens (colour, type, spacing, sizes, breakpoints)
- `lib/data/` — `RecipeApi` interface, HTTP implementation, in-memory fake, sample data
- `lib/models/` — API models
- `lib/state/` — shared `AppState` (saved flags, pantry revisions, current tab)
- `lib/screens/` — Home, Browse, Saved, Pantry, recipe detail, navigation shell
- `lib/widgets/` — shared UI (dot background, states, recipe card and grid)

Fonts (Inter, Newsreader; SIL OFL 1.1) are bundled in `assets/fonts`.
