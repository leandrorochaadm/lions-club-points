import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/theme/lions_palette.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:tekton_core/tekton_core.dart' show AppFontFamily;

void main() {
  group('lionsPalette', () {
    test('light colors match the brand', () {
      final c = lionsPalette.light;
      expect(c.primary, const Color(0xFF0057A8));
      expect(c.onPrimary, const Color(0xFFFFFFFF));
      expect(c.accent, const Color(0xFFFFCC00));
      expect(c.onAccent, const Color(0xFF0057A8));
      expect(c.background, const Color(0xFFF5F6F8));
      expect(c.surface, const Color(0xFFFFFFFF));
      expect(c.text, const Color(0xFF1C1C1E));
      expect(c.textMuted, const Color(0xFF676F7A));
      expect(c.border, const Color(0xFF838C97));
      expect(c.error, const Color(0xFFB3261E));
      expect(c.success, const Color(0xFF004F3B));
      expect(c.warning, const Color(0xFFBF7A37));
    });
    test('dark colors match the brand', () {
      final c = lionsPalette.dark;
      expect(c.primary, const Color(0xFF4884CB));
      expect(c.onPrimary, const Color(0xFF0D1219));
      expect(c.accent, const Color(0xFFFFCC00));
      expect(c.onAccent, const Color(0xFF0D1219));
      expect(c.background, const Color(0xFF0D1219));
      expect(c.surface, const Color(0xFF161C24));
      expect(c.text, const Color(0xFFE9EFF7));
      expect(c.textMuted, const Color(0xFF9099A5));
      expect(c.border, const Color(0xFF646D77));
      expect(c.error, const Color(0xFFD17275));
      expect(c.success, const Color(0xFF78BEA4));
      expect(c.warning, const Color(0xFFD99A4E));
    });
  });

  test('lionsFontPairing uses Atkinson Hyperlegible Next', () {
    expect(lionsFontPairing.heading, AppFontFamily.atkinsonHyperlegibleNext);
    expect(lionsFontPairing.body, AppFontFamily.atkinsonHyperlegibleNext);
  });

  test('LionsSizes values', () {
    expect(LionsSizes.maxContentWidth, 640);
    expect(LionsSizes.listRowHeight, 60);
  });
}
