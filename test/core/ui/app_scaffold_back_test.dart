import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

/// A seta de voltar do `AppScaffold`, tela por tela.
///
/// O cenário que este arquivo cobre é o pior deles, e é o principal do clube: o
/// app **instalado no iPhone**, em `display: standalone`. Ali não existe botão
/// de voltar do sistema nem barra do navegador — e quem abriu o link colado no
/// WhatsApp chega com a pilha vazia. Se o `AppScaffold` não mostrar a saída,
/// não há saída.
///
/// Por isso cada caso monta a tela **direto no endereço**, sem histórico: é a
/// condição em que a seta precisa cair no endereço pai em vez de desaparecer.

/// Endereços concretos de todas as telas internas, com o pai de cada um.
/// Espelha a lista de `test/core/routing/back_navigation_test.dart`.
const Map<String, String> _telasInternas = {
  '/c/modelo-7k2m/2026-2027/pontos': '/c/modelo-7k2m/2026-2027',
  '/c/modelo-7k2m/2026-2027/associado/m1': '/c/modelo-7k2m/2026-2027',
  '/clube/associados': '/clube',
  '/clube/associados/colar': '/clube/associados',
  '/clube/associados/m1': '/clube/associados',
  '/clube/eventos': '/clube',
  '/clube/eventos/novo': '/clube/eventos',
  '/clube/eventos/a1/editar': '/clube/eventos',
  '/clube/tipos-evento': '/clube',
  '/clube/acessos': '/clube',
  '/clube/encerrar-ano': '/clube',
  '/clube/aprovacoes': '/clube',
};

/// Monta o `AppScaffold` em [inicial] com rotas planas — de propósito.
///
/// Rota plana reproduz o link aberto direto: nada abaixo na pilha. O título de
/// cada tela é o próprio endereço, então o teste lê para onde a seta levou.
Future<void> _pumpEm(
  WidgetTester tester,
  String inicial, {
  Widget? drawer,
  bool showBack = true,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer();
  addTearDown(container.dispose);

  final enderecos = {..._telasInternas.keys, ..._telasInternas.values};
  final router = GoRouter(
    initialLocation: inicial,
    routes: [
      for (final endereco in enderecos)
        GoRoute(
          path: endereco,
          builder: (context, state) => AppScaffold(
            title: endereco,
            showBack: showBack,
            drawer: endereco == inicial ? drawer : null,
            body: const Text('conteúdo'),
          ),
        ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light(),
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
  await tester.pumpAndSettle();
}

void main() {
  group('toda tela interna tem seta de voltar, mesmo sem histórico', () {
    _telasInternas.forEach((endereco, pai) {
      testWidgets('$endereco mostra a seta e volta para $pai', (tester) async {
        await _pumpEm(tester, endereco);

        expect(
          find.byKey(AppScaffoldKeys.backButton),
          findsOneWidget,
          reason: '$endereco ficou sem saída — no iPhone isso prende o usuário',
        );

        await tester.tap(find.byKey(AppScaffoldKeys.backButton));
        await tester.pumpAndSettle();

        // O título é o endereço: chegar no pai é a prova de que a seta levou
        // ao lugar certo, e não a lugar nenhum.
        expect(find.text(pai), findsOneWidget);
      });
    });
  });

  group('onde não deve haver seta', () {
    testWidgets('ranking do clube é fim de linha', (tester) async {
      await _pumpEm(tester, Routes.club);

      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
    });

    testWidgets('ranking público é fim de linha', (tester) async {
      await _pumpEm(tester, '/c/modelo-7k2m/2026-2027');

      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
    });

    // REQ-105: the tabs of the board bar have no back arrow
    for (final tab in [Routes.pendingApprovals, Routes.activities, Routes.members]) {
      testWidgets('a aba $tab da Diretoria não mostra seta', (tester) async {
        await _pumpEm(tester, tab, showBack: false);

        expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
      });
    }

    testWidgets('showBack falso apaga a seta mesmo havendo pai', (
      tester,
    ) async {
      await _pumpEm(tester, '/clube/eventos/novo', showBack: false);

      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
    });

    testWidgets('onde há gaveta, o canto esquerdo é o menu', (tester) async {
      // A gaveta tem precedência: duas coisas no mesmo canto seria uma delas
      // inalcançável.
      await _pumpEm(
        tester,
        '/clube/eventos',
        drawer: const Drawer(child: Text('menu')),
      );

      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
      expect(find.byIcon(Icons.menu), findsOneWidget);
    });
  });

  testWidgets('havendo histórico, a seta volta pela pilha e não pelo pai', (
    tester,
  ) async {
    // Chegou em "novo lançamento" a partir do ranking (não da lista de
    // avulsos): voltar precisa devolver ao ranking, de onde a pessoa veio.
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final router = GoRouter(
      initialLocation: Routes.club,
      routes: [
        GoRoute(
          path: Routes.club,
          builder: (context, state) => AppScaffold(
            title: 'ranking',
            body: TextButton(
              onPressed: () => context.go(Routes.newActivity),
              child: const Text('lançar'),
            ),
          ),
        ),
        GoRoute(
          path: Routes.activities,
          builder: (context, state) => const AppScaffold(title: 'eventos', body: Text('lista')),
          routes: [
            GoRoute(
              path: 'novo',
              builder: (context, state) => const AppScaffold(title: 'nova', body: Text('formulário')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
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
    await tester.pumpAndSettle();

    await tester.tap(find.text('lançar'));
    await tester.pumpAndSettle();
    expect(find.text('nova'), findsOneWidget);

    await tester.tap(find.byKey(AppScaffoldKeys.backButton));
    await tester.pumpAndSettle();

    expect(find.text('eventos'), findsOneWidget);
  });
}
