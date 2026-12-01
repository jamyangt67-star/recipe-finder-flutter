import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;

/// Every visual token the app uses lives in this file: colours, type,
/// spacing, radii, control sizes and breakpoints.

// ---------------------------------------------------------------------------
// Colour: white, warm greys, and one accent (paprika).
// ---------------------------------------------------------------------------
abstract final class AppColors {
  static const background = Color(0xFFFFFFFF);

  /// Dots of the background pattern (~7% black, warm).
  static const dot = Color(0xFFE9E6E1);

  static const ink = Color(0xFF1C1A18);

  /// Secondary text. 5.7:1 on white.
  static const muted = Color(0xFF6B6661);

  static const hairline = Color(0xFFE8E5E0);

  /// Image placeholders and skeletons.
  static const placeholder = Color(0xFFF3F1EE);

  /// The single accent: primary action, active navigation, match indicator,
  /// focus ring. 5.9:1 on white.
  static const accent = Color(0xFFA8431F);
  static const accentSoft = Color(0xFFF7EAE4);

  static const error = Color(0xFFB3261E);
}

// ---------------------------------------------------------------------------
// Spacing (4/8 grid), radii, sizes, breakpoints.
// ---------------------------------------------------------------------------
abstract final class Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 48;
  static const double page = 64;
}

abstract final class Radii {
  static const double control = 8;
  static const double image = 12;
  static const control8 = BorderRadius.all(Radius.circular(control));
  static const image12 = BorderRadius.all(Radius.circular(image));
}

abstract final class Sizes {
  /// Height of buttons and text fields; also the minimum touch target.
  static const double control = 48;
  static const double icon = 20;
  static const double contentMax = 1200;
  static const double readingMax = 720;
  static const double railWidth = 88;
}

abstract final class Breakpoints {
  /// At and above this width: side navigation, multi-column layouts.
  static const double expanded = 840;
  static const double medium = 600;
  static const double large = 1200;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;

  /// Horizontal page padding for a given viewport width.
  static double gutter(double width) {
    if (width >= large) return Space.section;
    if (width >= medium) return Space.xxl;
    return Space.lg;
  }
}

// ---------------------------------------------------------------------------
// Type: Newsreader (serif) for titles and recipe names, Inter for everything
// else. Five sizes: 12 / 14 / 16 / 20 / 28.
// ---------------------------------------------------------------------------
abstract final class AppType {
  static const sans = 'Inter';
  static const serif = 'Newsreader';

  /// Screen titles and the recipe name on the detail screen.
  static const title = TextStyle(
    fontFamily: serif,
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.4,
    color: AppColors.ink,
  );

  /// Recipe names on cards, sub-headings.
  static const heading = TextStyle(
    fontFamily: serif,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    color: AppColors.ink,
  );

  /// Reading text: steps, ingredient names, list rows.
  static const body = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    height: 1.55,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );

  /// UI text: buttons, meta lines, secondary info.
  static const label = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );

  static const meta = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
  );

  /// Small caps labels for sections and categories.
  static const overline = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
    color: AppColors.muted,
  );
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.accent,
    onPrimary: Colors.white,
    primaryContainer: AppColors.accentSoft,
    onPrimaryContainer: AppColors.accent,
    secondary: AppColors.ink,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.accentSoft,
    onSecondaryContainer: AppColors.accent,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.placeholder,
    outline: AppColors.hairline,
    outlineVariant: AppColors.hairline,
    error: AppColors.error,
    onError: Colors.white,
  );

  const textTheme = TextTheme(
    headlineSmall: AppType.title,
    titleLarge: AppType.heading,
    titleMedium: AppType.heading,
    bodyLarge: AppType.body,
    bodyMedium: AppType.label,
    bodySmall: AppType.meta,
    labelLarge: AppType.label,
    labelMedium: AppType.label,
    labelSmall: AppType.overline,
  );

  final overlay = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.pressed)) {
      return AppColors.ink.withValues(alpha: 0.10);
    }
    if (states.contains(WidgetState.focused)) {
      return AppColors.accent.withValues(alpha: 0.14);
    }
    if (states.contains(WidgetState.hovered)) {
      return AppColors.ink.withValues(alpha: 0.05);
    }
    return null;
  });

  const buttonShape = RoundedRectangleBorder(borderRadius: Radii.control8);
  const buttonSize = Size(Sizes.control, Sizes.control);
  const buttonPadding = EdgeInsets.symmetric(horizontal: Space.lg);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppType.sans,
    textTheme: textTheme,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    dividerTheme: const DividerThemeData(
      color: AppColors.hairline,
      thickness: 1,
      space: 1,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        padding: const WidgetStatePropertyAll(buttonPadding),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(AppType.label),
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? AppColors.placeholder
              : AppColors.accent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.disabled) ? AppColors.muted : Colors.white,
        ),
        overlayColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.pressed)) {
            return Colors.black.withValues(alpha: 0.16);
          }
          if (s.contains(WidgetState.hovered) ||
              s.contains(WidgetState.focused)) {
            return Colors.black.withValues(alpha: 0.10);
          }
          return null;
        }),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        padding: const WidgetStatePropertyAll(buttonPadding),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(AppType.label),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        side: WidgetStateProperty.resolveWith(
          (s) => BorderSide(
            color: s.contains(WidgetState.focused)
                ? AppColors.accent
                : AppColors.hairline,
            width: s.contains(WidgetState.focused) ? 2 : 1,
          ),
        ),
        overlayColor: overlay,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Space.md),
        ),
        shape: const WidgetStatePropertyAll(buttonShape),
        textStyle: const WidgetStatePropertyAll(AppType.label),
        foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
        overlayColor: overlay,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(buttonSize),
        iconSize: const WidgetStatePropertyAll(Sizes.icon),
        shape: const WidgetStatePropertyAll(buttonShape),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled)
              ? AppColors.hairline
              : AppColors.ink,
        ),
        overlayColor: overlay,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.background,
      isDense: false,
      constraints: const BoxConstraints(minHeight: Sizes.control),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: 12,
      ),
      hintStyle: AppType.body.copyWith(color: AppColors.muted),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: const OutlineInputBorder(
        borderRadius: Radii.control8,
        borderSide: BorderSide(color: AppColors.hairline),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: Radii.control8,
        borderSide: BorderSide(color: AppColors.hairline),
      ),
      hoverColor: Colors.transparent,
      focusedBorder: const OutlineInputBorder(
        borderRadius: Radii.control8,
        borderSide: BorderSide(color: AppColors.accent, width: 2),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: Radii.control8,
        borderSide: BorderSide(color: AppColors.error),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.background,
      selectedColor: AppColors.accentSoft,
      disabledColor: AppColors.placeholder,
      side: WidgetStateBorderSide.resolveWith(
        (s) => BorderSide(
          color: s.contains(WidgetState.selected)
              ? AppColors.accentSoft
              : AppColors.hairline,
        ),
      ),
      shape: const RoundedRectangleBorder(borderRadius: Radii.control8),
      labelStyle: AppType.label,
      secondaryLabelStyle: AppType.label.copyWith(color: AppColors.accent),
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      indicatorColor: AppColors.accentSoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: Radii.control8,
      ),
      labelTextStyle: WidgetStateTextStyle.resolveWith(
        (s) => AppType.overline.copyWith(
          letterSpacing: 0,
          color: s.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 22,
          color: s.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.muted,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
      minWidth: Sizes.railWidth,
      minExtendedWidth: 220,
      indicatorColor: AppColors.accentSoft,
      indicatorShape: const RoundedRectangleBorder(
        borderRadius: Radii.control8,
      ),
      selectedIconTheme: const IconThemeData(color: AppColors.accent, size: 22),
      unselectedIconTheme: const IconThemeData(
        color: AppColors.muted,
        size: 22,
      ),
      selectedLabelTextStyle: AppType.label.copyWith(color: AppColors.accent),
      unselectedLabelTextStyle: AppType.label.copyWith(color: AppColors.muted),
      labelType: NavigationRailLabelType.all,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: AppType.label.copyWith(color: Colors.white),
      actionTextColor: const Color(0xFFF2B8A2),
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: Radii.control8),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: Radii.image12,
        side: BorderSide(color: AppColors.hairline),
      ),
      titleTextStyle: AppType.heading,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: Radii.control8,
      ),
      textStyle: AppType.overline.copyWith(
        color: Colors.white,
        letterSpacing: 0,
      ),
      waitDuration: const Duration(milliseconds: 400),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.accent,
      linearTrackColor: AppColors.hairline,
      circularTrackColor: Colors.transparent,
    ),
    scrollbarTheme: const ScrollbarThemeData(
      thickness: WidgetStatePropertyAll(4),
      radius: Radius.circular(2),
    ),
  );
}

/// Native Android/iOS scroll physics, without Android's stretch effect
/// (it distorts photos and reads as shaking).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// How far beyond the screen lists build and start loading photos, so they
/// are ready before they scroll into view.
const kPreloadExtent = ScrollCacheExtent.viewport(2);
