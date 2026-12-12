import 'package:flutter/material.dart';
import 'package:lions_club_points/core/theme/lions_palette.dart';
import 'package:tekton_core/tekton_core.dart' show AppTheme, TabularText;

/// App themes: the `tekton_core` theme with the Lions brand, in light and dark.
///
/// Built once, so `MaterialApp` gets the same instance on every build.
abstract final class LionsTheme {
  static final ThemeData light = AppTheme.lightOf(lionsPalette, fontPairing: lionsFontPairing);
  static final ThemeData dark = AppTheme.darkOf(lionsPalette, fontPairing: lionsFontPairing);
}

/// Theme-derived styles used by more than one screen, so widgets don't repeat the style math.
extension AppTextStyles on ThemeData {
  /// Score numbers: tabular width, so the column doesn't jitter between ranking rows.
  TextStyle get tabularNumber => textTheme.titleMedium!.tabular;

  /// Label of a section inside a screen ('PARTICIPANTES'). Muted on purpose: it separates without competing
  /// with the content.
  TextStyle get sectionLabel => textTheme.labelLarge!.copyWith(color: colorScheme.onSurfaceVariant);

  /// 1st place position: the only use of the yellow accent in the ranking.
  TextStyle get firstPlaceStyle => textTheme.headlineSmall!.copyWith(color: colorScheme.secondary);

  /// 2nd and 3rd place: same size, regular text color.
  TextStyle get podiumStyle => textTheme.headlineSmall!;

  /// 4th place onwards.
  TextStyle get rankStyle => textTheme.titleMedium!.copyWith(color: colorScheme.onSurfaceVariant).tabular;
}
