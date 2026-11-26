// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract class FluffyThemes {
  static const double columnWidth = 380.0;

  static const double maxTimelineWidth = columnWidth * 2;

  static const double navRailWidth = 80.0;

  static bool isColumnModeByWidth(double width) =>
      width > columnWidth * 2 + navRailWidth;

  static bool isColumnMode(BuildContext context) =>
      isColumnModeByWidth(MediaQuery.sizeOf(context).width);

  static bool isThreeColumnMode(BuildContext context) =>
      MediaQuery.sizeOf(context).width > FluffyThemes.columnWidth * 3.5;

  static LinearGradient backgroundGradient(BuildContext context, int alpha) {
    final colorScheme = Theme.of(context).colorScheme;
    return LinearGradient(
      begin: Alignment.topCenter,
      colors: [
        colorScheme.primaryContainer.withAlpha(alpha),
        colorScheme.secondaryContainer.withAlpha(alpha),
        colorScheme.tertiaryContainer.withAlpha(alpha),
        colorScheme.primaryContainer.withAlpha(alpha),
      ],
    );
  }

  static const Duration animationDuration = Duration(milliseconds: 250);
  static const Curve animationCurve = Curves.easeInOut;

  static ThemeData buildTheme(
    BuildContext context,
    Brightness brightness, [
    Color? seed,
  ]) {
    // MUQAM: without a color picked in settings, the app uses the Wider
    // palette exactly. A picked color still builds a scheme from that seed.
    final colorScheme = seed == null
        ? MuqamColors.scheme(brightness)
        : ColorScheme.fromSeed(
            brightness: brightness,
            seedColor: seed,
            dynamicSchemeVariant: DynamicSchemeVariant.rainbow,
          );
    final isColumnMode = FluffyThemes.isColumnMode(context);
    final dividerColor = colorScheme.outlineVariant;
    const pill = StadiumBorder();
    final textTheme =
        Typography.material2021(platform: Theme.of(context).platform)
            .englishLike
            .merge(
              brightness == Brightness.dark
                  ? Typography.material2021().white
                  : Typography.material2021().black,
            )
            .apply(
              fontFamily: MuqamColors.fontFamily,
              fontFamilyFallback: MuqamColors.fontFamilyFallback,
              bodyColor: colorScheme.onSurface,
              displayColor: colorScheme.onSurface,
            );
    return ThemeData(
      visualDensity: VisualDensity.standard,
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: MuqamColors.fontFamily,
      fontFamilyFallback: MuqamColors.fontFamilyFallback,
      textTheme: textTheme,
      // MUQAM: light, rounded line icons (Material Symbols Rounded), in
      // step with the round stroke of the MUQAM mark.
      iconTheme: IconThemeData(
        color: colorScheme.onSurfaceVariant,
        weight: 300,
        opticalSize: 24,
      ),
      scaffoldBackgroundColor: colorScheme.surface,
      dividerColor: dividerColor,
      dividerTheme: DividerThemeData(color: dividerColor, space: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          iconColor: colorScheme.onSurface,
          disabledIconColor: colorScheme.onSurface,
          selectedBackgroundColor: colorScheme.primary,
          selectedForegroundColor: colorScheme.onPrimary,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        selectionColor: colorScheme.primary.withAlpha(64),
        selectionHandleColor: colorScheme.primary,
      ),
      // Fields are pills with a thin outline that turns Lapis on focus.
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuqamShell.pillRadius),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuqamShell.pillRadius),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MuqamShell.pillRadius),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
      ),
      // Filter chips: outlined pills, solid Lapis when selected.
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: colorScheme.surface,
        selectedColor: colorScheme.primary,
        secondarySelectedColor: colorScheme.primary,
        labelStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 15,
        ),
        secondaryLabelStyle: TextStyle(
          color: colorScheme.onPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BorderSide(color: colorScheme.primary)
              : BorderSide(color: colorScheme.outline),
        ),
        shape: pill,
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: isColumnMode ? 80 : 60,
        surfaceTintColor: colorScheme.surface,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: MuqamColors.fontFamily,
          fontFamilyFallback: MuqamColors.fontFamilyFallback,
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        actionsPadding: isColumnMode
            ? const EdgeInsets.symmetric(horizontal: 16.0)
            : null,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: brightness.reversed,
          statusBarBrightness: brightness,
          systemNavigationBarIconBrightness: brightness.reversed,
          systemNavigationBarColor: colorScheme.surface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: pill,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pill,
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size(64, 44),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          textStyle: const TextStyle(
            fontFamily: MuqamColors.fontFamily,
            fontFamilyFallback: MuqamColors.fontFamilyFallback,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pill,
          foregroundColor: colorScheme.primary,
          textStyle: const TextStyle(
            fontFamily: MuqamColors.fontFamily,
            fontFamilyFallback: MuqamColors.fontFamilyFallback,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: BorderSide(width: 1, color: colorScheme.outline),
          foregroundColor: colorScheme.onSurface,
          shape: pill,
          minimumSize: const Size(64, 44),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        strokeCap: StrokeCap.round,
        color: colorScheme.primary,
        refreshBackgroundColor: colorScheme.primaryContainer,
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: TextStyle(
          fontFamily: MuqamColors.fontFamily,
          fontFamilyFallback: MuqamColors.fontFamilyFallback,
          color: colorScheme.onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: MuqamColors.fontFamily,
          fontFamilyFallback: MuqamColors.fontFamilyFallback,
          color: colorScheme.onSurfaceVariant,
          fontSize: 15,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surface,
        surfaceTintColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuqamShell.cardRadius),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MuqamShell.cardRadius),
        ),
      ),
      snackBarTheme: isColumnMode
          ? const SnackBarThemeData(
              showCloseIcon: true,
              behavior: SnackBarBehavior.floating,
              width: FluffyThemes.columnWidth * 1.5,
            )
          : const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          shape: pill,
          padding: const EdgeInsets.all(16),
          textStyle: const TextStyle(
            fontFamily: MuqamColors.fontFamily,
            fontFamilyFallback: MuqamColors.fontFamilyFallback,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// MUQAM colors from the MUQAM brand guide: Lapis on the family grounds.
/// Light: Deep Lapis on Paper. Dark: Lapis on Void. Violet stays Rafiq's.
abstract class MuqamColors {
  static const String fontFamily = 'TitilliumWeb';
  static const List<String> fontFamilyFallback = ['Cairo'];

  static const Color lapis = Color(0xFF6AA2F2); // Lapis, on Void
  static const Color deepLapis = Color(0xFF1E4A8E); // Deep Lapis, on Paper
  static const Color lapisFill = Color(0xFF14366E); // Lapis Fill
  static const Color nightLapis = Color(0xFF0D1830); // Night Lapis
  static const Color lapisMist = Color(0xFFE4ECFB); // Lapis Mist
  static const Color voidColor = Color(0xFF07050F); // Void
  static const Color paper = Color(0xFFF6F5F9); // Paper

  static ColorScheme scheme(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  static const ColorScheme _light = ColorScheme(
    brightness: Brightness.light,
    primary: deepLapis,
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: lapisMist,
    onPrimaryContainer: lapisFill,
    primaryFixed: lapisMist,
    secondary: Color(0xFF2F63B0), // the nested-MUQAM ramp
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: lapisMist,
    onSecondaryContainer: Color(0xFF17141F),
    tertiary: lapisFill,
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFDCE8FA),
    onTertiaryContainer: lapisFill,
    error: Color(0xFFC8282B),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDECEC),
    onErrorContainer: Color(0xFFC8282B),
    surface: Color(0xFFFFFFFF), // cards
    onSurface: Color(0xFF17141F),
    onSurfaceVariant: Color(0xFF5B6270),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: paper, // the page
    surfaceContainer: Color(0xFFEFEEF4),
    surfaceContainerHigh: Color(0xFFE8E7EE),
    surfaceContainerHighest: Color(0xFFDAD8E2),
    outline: Color(0xFFC9C7D3),
    outlineVariant: Color(0xFFDAD8E2),
    inverseSurface: Color(0xFF17141F),
    onInverseSurface: Color(0xFFECEAF2),
    inversePrimary: lapis,
    surfaceTint: deepLapis,
    shadow: Color(0xFF0D1830),
    scrim: Color(0xC707050F),
  );

  static const ColorScheme _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: lapis,
    onPrimary: voidColor,
    primaryContainer: nightLapis,
    onPrimaryContainer: Color(0xFFA9C8F7),
    primaryFixed: lapisMist,
    secondary: Color(0xFFA9C8F7),
    onSecondary: voidColor,
    secondaryContainer: nightLapis,
    onSecondaryContainer: Color(0xFFD5DEEE),
    tertiary: Color(0xFFA9C8F7),
    onTertiary: voidColor,
    tertiaryContainer: Color(0xFF14243F),
    onTertiaryContainer: Color(0xFFA9C8F7),
    error: Color(0xFFFF6B6E),
    onError: voidColor,
    errorContainer: Color(0xFF3A1517),
    onErrorContainer: Color(0xFFFF6B6E),
    surface: Color(0xFF13111C), // cards
    onSurface: Color(0xFFECEAF2),
    onSurfaceVariant: Color(0xFF9AA1AE),
    surfaceContainerLowest: voidColor,
    surfaceContainerLow: Color(0xFF0B0913), // the page
    surfaceContainer: Color(0xFF1A1826),
    surfaceContainerHigh: Color(0xFF211E2E),
    surfaceContainerHighest: Color(0xFF262335),
    outline: Color(0xFF363247),
    outlineVariant: Color(0xFF262335),
    inverseSurface: Color(0xFFECEAF2),
    onInverseSurface: Color(0xFF17141F),
    inversePrimary: deepLapis,
    surfaceTint: lapis,
    shadow: Color(0xFF000000),
    scrim: Color(0xCC000000),
  );
}

/// MUQAM shell: sizes and the white rounded card used on wide screens.
abstract class MuqamShell {
  static const double gutter = 16;
  static const double cardRadius = 20; // --r-xl
  static const double pillRadius = 999;

  static Widget card(BuildContext context, Widget child, {bool end = true}) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: gutter,
        bottom: gutter,
        start: end ? 0 : gutter,
        end: gutter,
      ),
      child: Material(
        color: theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(cardRadius),
        child: child,
      ),
    );
  }
}

extension on Brightness {
  Brightness get reversed =>
      this == Brightness.dark ? Brightness.light : Brightness.dark;
}

// MUQAM: own messages are solid Lapis (Deep Lapis on Paper, Lapis on Void). No gradient, so both bubble colors are the same.
extension BubbleColorTheme on ThemeData {
  Color get bubbleColor => colorScheme.primary;

  Color get onBubbleColor => colorScheme.onPrimary;

  Color get secondaryBubbleColor => colorScheme.primary;
}
