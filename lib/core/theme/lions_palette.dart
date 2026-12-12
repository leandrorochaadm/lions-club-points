import 'package:flutter/painting.dart';
import 'package:tekton_core/tekton_core.dart' show AppFontFamily, AppFontPairing, TektonColors, TektonPalette;

// Lions brand palette; contrast checked with `palette.py check` in light and dark.
// The yellow accent is only a highlight (1st place, trophy), never a background for white text.
const TektonPalette lionsPalette = TektonPalette(
  light: TektonColors(
    primary: Color(0xFF0057A8), // ui-lint: ignore UI001 brand palette definition
    onPrimary: Color(0xFFFFFFFF), // ui-lint: ignore UI001 brand palette definition
    accent: Color(0xFFFFCC00), // ui-lint: ignore UI001 brand palette definition
    onAccent: Color(0xFF0057A8), // ui-lint: ignore UI001 brand palette definition
    background: Color(0xFFF5F6F8), // ui-lint: ignore UI001 brand palette definition
    surface: Color(0xFFFFFFFF), // ui-lint: ignore UI001 brand palette definition
    text: Color(0xFF1C1C1E), // ui-lint: ignore UI001 brand palette definition
    textMuted: Color(0xFF676F7A), // ui-lint: ignore UI001 brand palette definition
    border: Color(0xFF838C97), // ui-lint: ignore UI001 brand palette definition
    error: Color(0xFFB3261E), // ui-lint: ignore UI001 brand palette definition
    success: Color(0xFF004F3B), // ui-lint: ignore UI001 brand palette definition
    warning: Color(0xFFBF7A37), // ui-lint: ignore UI001 brand palette definition
  ),
  dark: TektonColors(
    primary: Color(0xFF4884CB), // ui-lint: ignore UI001 brand palette definition
    onPrimary: Color(0xFF0D1219), // ui-lint: ignore UI001 brand palette definition
    accent: Color(0xFFFFCC00), // ui-lint: ignore UI001 brand palette definition
    onAccent: Color(0xFF0D1219), // ui-lint: ignore UI001 brand palette definition
    background: Color(0xFF0D1219), // ui-lint: ignore UI001 brand palette definition
    surface: Color(0xFF161C24), // ui-lint: ignore UI001 brand palette definition
    text: Color(0xFFE9EFF7), // ui-lint: ignore UI001 brand palette definition
    textMuted: Color(0xFF9099A5), // ui-lint: ignore UI001 brand palette definition
    border: Color(0xFF646D77), // ui-lint: ignore UI001 brand palette definition
    error: Color(0xFFD17275), // ui-lint: ignore UI001 brand palette definition
    success: Color(0xFF78BEA4), // ui-lint: ignore UI001 brand palette definition
    warning: Color(0xFFD99A4E), // ui-lint: ignore UI001 brand palette definition
  ),
);

const AppFontPairing lionsFontPairing = AppFontPairing(
  heading: AppFontFamily.atkinsonHyperlegibleNext,
  body: AppFontFamily.atkinsonHyperlegibleNext,
);
