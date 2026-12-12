import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/theme/lions_palette.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each theme has its own brightness', () {
    expect(LionsTheme.light.brightness, Brightness.light);
    expect(LionsTheme.dark.brightness, Brightness.dark);
  });

  test('primary color comes from the Lions palette', () {
    expect(LionsTheme.light.colorScheme.primary, lionsPalette.light.primary);
    expect(LionsTheme.dark.colorScheme.primary, lionsPalette.dark.primary);
  });

  test('1st place uses the accent color', () {
    for (final theme in [LionsTheme.light, LionsTheme.dark]) {
      expect(theme.firstPlaceStyle.color, theme.colorScheme.secondary);
    }
  });

  test('score numbers are tabular', () {
    for (final theme in [LionsTheme.light, LionsTheme.dark]) {
      expect(theme.tabularNumber.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(theme.rankStyle.fontFeatures, contains(const FontFeature.tabularFigures()));
    }
  });

  test('themes are built once', () {
    expect(identical(LionsTheme.light, LionsTheme.light), isTrue);
    expect(identical(LionsTheme.dark, LionsTheme.dark), isTrue);
  });
}
