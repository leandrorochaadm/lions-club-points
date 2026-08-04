import 'package:flutter/material.dart';

/// Tema único do aplicativo.
///
/// **É o único arquivo do projeto que declara cor, raio ou tamanho de fonte.**
/// Toda tela lê de `Theme.of(context)` — se um widget precisa de um valor que
/// não está aqui, o valor entra aqui, não no widget.
///
/// Direção visual: sóbria, densa e institucional — a caderneta do secretário,
/// organizada e legível, não um painel de métricas colorido.
abstract final class AppTheme {
  /// Azul Lions. Cor de ação: barra superior, botões principais, links.
  static const Color lionsBlue = Color(0xFF0057A8);

  /// Amarelo Lions. Só destaque: o 1º lugar do ranking e o troféu.
  /// Nunca como fundo de texto — branco sobre amarelo não passa em contraste.
  static const Color lionsYellow = Color(0xFFFFCC00);

  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _background = Color(0xFFF5F6F8);
  static const Color _ink = Color(0xFF1C1C1E);
  static const Color _danger = Color(0xFFB3261E);

  /// Escala de espaçamento — nenhum valor fora dela.
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space24 = 24;
  static const double space32 = 32;

  /// Margem lateral padrão da tela.
  static const double screenPadding = space16;

  /// Largura máxima do conteúdo em telas grandes. Mobile first: uma coluna,
  /// centralizada, sem layout paralelo de duas colunas.
  static const double maxContentWidth = 640;

  /// Altura das linhas de lista — densidade suficiente para ver muitos nomes
  /// de uma vez, respeitando o toque mínimo de 48.
  static const double listRowHeight = 60;

  /// Toque mínimo acessível.
  static const double minTouchTarget = 48;

  static const double cardRadius = 12;
  static const double buttonRadius = 8;

  /// Tema claro. O escuro fica para depois.
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: lionsBlue,
      primary: lionsBlue,
      onPrimary: Colors.white,
      secondary: lionsYellow,
      // Sobre o amarelo, sempre azul — nunca branco.
      onSecondary: lionsBlue,
      surface: _surface,
      onSurface: _ink,
      error: _danger,
      onError: Colors.white,
    );

    final text = _textTheme(scheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _background,
      textTheme: text,
      // Elevação 0 em geral; 1 apenas em barra fixa e diálogo.
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onPrimary),
      ),
      dividerTheme: DividerThemeData(
        // Divisórias finas em vez de sombra para separar itens de lista.
        thickness: 1,
        space: 1,
        color: scheme.outlineVariant,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(minTouchTarget),
          textStyle: text.titleMedium,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size.fromHeight(minTouchTarget),
          textStyle: text.titleMedium,
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: text.titleMedium,
          minimumSize: const Size(minTouchTarget, minTouchTarget),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: space12,
          vertical: space12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        labelStyle: text.bodyMedium,
        helperStyle: text.bodySmall,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: screenPadding),
        minVerticalPadding: space8,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(space4),
        ),
      ),
      dialogTheme: DialogThemeData(
        elevation: 1,
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surface,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        textStyle: text.bodyLarge,
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: scheme.surface,
        elevation: 1,
      ),
    );
  }

  /// Três tamanhos e dois pesos resolvem a interface inteira:
  /// 22 (título de tela) · 16 (conteúdo) · 13 (apoio); 600 e 400.
  ///
  /// Sem `google_fonts`: a tipografia é a padrão do Flutter, para não baixar
  /// fonte externa no primeiro acesso — coerente com o risco de carga inicial
  /// do PWA em conexão ruim.
  static TextTheme _textTheme(ColorScheme scheme) {
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    return TextTheme(
      // Título de tela.
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      // Nome do associado, rótulo de botão.
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      // Cabeçalho de grupo de lista.
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: muted,
        letterSpacing: 0.6,
      ),
      // Conteúdo.
      bodyLarge: TextStyle(fontSize: 16, color: ink),
      bodyMedium: TextStyle(fontSize: 16, color: ink),
      // Texto de apoio: participações, datas, observações.
      bodySmall: TextStyle(fontSize: 13, color: muted),
      labelLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      labelSmall: TextStyle(fontSize: 13, color: muted),
      // Posição no pódio (1º ao 3º).
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    );
  }
}

/// Estilos derivados do tema que aparecem em mais de uma tela.
///
/// Existe para que o widget continue lendo tudo do contexto, sem repetir o
/// cálculo do estilo em cada tela.
extension AppTextStyles on ThemeData {
  /// Números de pontuação: largura tabular, para a coluna não dançar entre as
  /// linhas do ranking.
  TextStyle get tabularNumber => textTheme.titleMedium!.copyWith(
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Rótulo de uma seção dentro da tela ('PARTICIPANTES'), acima do bloco que
  /// ele nomeia. Atenuado de propósito: separa sem competir com o conteúdo.
  TextStyle get sectionLabel => textTheme.labelLarge!.copyWith(color: colorScheme.onSurfaceVariant);

  /// Posição do 1º colocado — o único uso do amarelo no ranking.
  TextStyle get firstPlaceStyle => textTheme.headlineSmall!.copyWith(color: AppTheme.lionsYellow);

  /// Posição do 2º e do 3º: mesmo tamanho, cor de texto comum.
  TextStyle get podiumStyle => textTheme.headlineSmall!;

  /// Posição do 4º em diante.
  TextStyle get rankStyle => textTheme.titleMedium!.copyWith(
    color: colorScheme.onSurfaceVariant,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
