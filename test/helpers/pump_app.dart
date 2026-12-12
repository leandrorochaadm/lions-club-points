import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';

/// Monta um widget dentro do aplicativo real: mesmo tema, mesmo locale.
///
/// **Nenhum teste de tela toca o Supabase.** Os providers vêm sobrescritos no
/// [container] que o teste monta; o que não for sobrescrito não deve ser
/// alcançado.
///
/// O container é criado pelo próprio teste — e não passado como lista de
/// overrides — porque o tipo `Override` não faz parte da API pública do
/// Riverpod 3, e um helper não pode nomeá-lo.
/// Monta a tela dentro de um roteador de verdade.
///
/// Necessário quando a tela navega com `go_router` — sem ele, `context.go`
/// levanta "No GoRouter found in context" e derruba o teste. As rotas de
/// destino viram telas de marcação: o que interessa é para onde se foi.
Future<void> pumpAppWithRouter(
  WidgetTester tester,
  Widget home, {
  required ProviderContainer container,
  List<String> destinations = const [],
  Size size = const Size(360, 780),
  String path = '/',
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool reduceMotion = false,
  TargetPlatform? platform,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);

  // [path] mounts [home] somewhere else, so that a screen that goes to `/` can be told apart from it.
  final router = GoRouter(
    initialLocation: path,
    routes: [
      GoRoute(path: path, builder: (context, state) => home),
      for (final path in destinations)
        GoRoute(
          path: path,
          builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
        ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: _themeFor(brightness, platform),
        builder: (context, child) => _withMedia(
          context,
          child,
          brightness: brightness,
          textScale: textScale,
          reduceMotion: reduceMotion,
        ),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
}

Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  required ProviderContainer container,
  Size size = const Size(360, 780),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool reduceMotion = false,
  TargetPlatform? platform,
}) async {
  // 360 px é a largura de referência do projeto: se a tela não funciona aí,
  // não funciona no celular do secretário.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: _themeFor(brightness, platform),
        builder: (context, child) => _withMedia(
          context,
          child,
          brightness: brightness,
          textScale: textScale,
          reduceMotion: reduceMotion,
        ),
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    ),
  );
}

ThemeData _themeFor(Brightness brightness, TargetPlatform? platform) {
  final theme = brightness == Brightness.dark ? LionsTheme.dark : LionsTheme.light;
  return platform == null ? theme : theme.copyWith(platform: platform);
}

// Simulates the device settings. A parameter left at its default keeps what the platform reports, so tests that
// fake it through `platformDispatcher` still work.
Widget _withMedia(
  BuildContext context,
  Widget? child, {
  required Brightness brightness,
  required double textScale,
  required bool reduceMotion,
}) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: textScale == 1 ? null : TextScaler.linear(textScale),
      disableAnimations: reduceMotion ? true : null,
      platformBrightness: brightness == Brightness.dark ? brightness : null,
    ),
    child: child!,
  );
}
