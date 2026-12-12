import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';

import '../../helpers/pump_app.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';

/// Andaime padrão de todas as telas: mobile first, com o mesmo layout
/// limitado a 640 px nas telas maiores.
void main() {
  testWidgets('sem título nem barra inferior, não monta AppBar', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AppScaffold(body: Text('conteúdo')),
      container: ProviderContainer(),
    );

    expect(find.byKey(AppScaffoldKeys.scaffold), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(BottomAppBar), findsNothing);
    expect(find.text('conteúdo'), findsOneWidget);
  });

  testWidgets('título simples monta AppBar com o texto', (tester) async {
    await pumpApp(
      tester,
      const AppScaffold(title: 'Ranking', body: Text('conteúdo')),
      container: ProviderContainer(),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Ranking'), findsOneWidget);
  });

  testWidgets('titleWidget substitui o título simples', (tester) async {
    await pumpApp(
      tester,
      const AppScaffold(
        titleWidget: Text('Clube · 2026/2027'),
        body: Text('conteúdo'),
      ),
      container: ProviderContainer(),
    );

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Clube · 2026/2027'), findsOneWidget);
  });

  testWidgets('ações aparecem na barra', (tester) async {
    await pumpApp(
      tester,
      const AppScaffold(
        title: 'Tela',
        actions: [Icon(Icons.add)],
        body: Text('conteúdo'),
      ),
      container: ProviderContainer(),
    );

    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('drawer aparece quando informado', (tester) async {
    await pumpApp(
      tester,
      const AppScaffold(
        title: 'Tela',
        drawer: Drawer(child: Text('menu')),
        body: Text('conteúdo'),
      ),
      container: ProviderContainer(),
    );

    // Fechado, o `Drawer` não fica no layout visível. Nesta tela — a
    // primeira da pilha — não há como voltar, então `automaticallyImplyLeading`
    // também apaga o ícone de menu automático; abre-se direto pelo
    // `ScaffoldState`, como o próprio `Scaffold` permite.
    tester.state<ScaffoldState>(find.byKey(AppScaffoldKeys.scaffold)).openDrawer();
    await tester.pumpAndSettle();

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('menu'), findsOneWidget);
  });

  testWidgets('barra inferior encolhe à altura do conteúdo dela', (
    tester,
  ) async {
    // Sem `shrinkWrap`, o `Align` se expande até a altura máxima e o corpo
    // fica com altura zero — a lista some sem erro nenhum.
    await pumpApp(
      tester,
      AppScaffold(
        title: 'Tela',
        body: const Text('conteúdo'),
        bottomBar: Container(height: 48, color: Colors.red),
      ),
      container: ProviderContainer(),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.bottomNavigationBar, isNotNull);
    expect(find.text('conteúdo'), findsOneWidget);
  });

  testWidgets('em tela larga, o conteúdo fica limitado a 640 px', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AppScaffold(title: 'Tela', body: Text('conteúdo')),
      container: ProviderContainer(),
      size: const Size(1200, 800),
    );

    final constrained = tester.widgetList<ConstrainedBox>(
      find.byType(ConstrainedBox),
    );
    expect(
      constrained.any(
        (w) => w.constraints.maxWidth == LionsSizes.maxContentWidth,
      ),
      isTrue,
    );
  });

  testWidgets('showBack falso não mostra seta de voltar mesmo podendo voltar', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (context) => const AppScaffold(
                    title: 'Sem volta',
                    showBack: false,
                    body: Text('conteúdo'),
                  ),
                ),
              ),
              child: const Text('entrar'),
            ),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Sem volta'), findsOneWidget);
    expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
  });

  testWidgets('showBack (padrão) mostra a seta quando dá para voltar', (
    tester,
  ) async {
    await pumpAppWithRouter(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (context) => const AppScaffold(
                    title: 'Com volta',
                    body: Text('conteúdo'),
                  ),
                ),
              ),
              child: const Text('entrar'),
            ),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    await tester.tap(find.text('entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Com volta'), findsOneWidget);
    expect(find.byKey(AppScaffoldKeys.backButton), findsOneWidget);
  });

  // A phone with a notch of 47 px and a gesture bar of 34 px: no title or button under them
  testWidgets('should keep the body inside the safe area', (tester) async {
    await pumpApp(
      tester,
      const MediaQuery(
        data: MediaQueryData(size: Size(360, 780), padding: EdgeInsets.only(top: 47, bottom: 34)),
        child: AppScaffold(body: SizedBox.expand(key: Key('corpo'))),
      ),
      container: ProviderContainer(),
    );

    final body = tester.getRect(find.byKey(const Key('corpo')));
    expect(body.top, greaterThanOrEqualTo(47));
    expect(body.bottom, lessThanOrEqualTo(tester.view.physicalSize.height / tester.view.devicePixelRatio - 34));
  });

  // REQ-105: inside the board bar, the bottom inset is consumed by the bar: no extra gap above it
  testWidgets('should not double the bottom gap above a bottom bar', (tester) async {
    await pumpApp(
      tester,
      MediaQuery(
        data: const MediaQueryData(size: Size(360, 780), padding: EdgeInsets.only(bottom: 34)),
        child: Builder(
          builder: (context) => MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: const AppScaffold(body: SizedBox.expand(key: Key('corpo'))),
          ),
        ),
      ),
      container: ProviderContainer(),
    );

    final screen = tester.getRect(find.byKey(AppScaffoldKeys.scaffold));
    expect(tester.getRect(find.byKey(const Key('corpo'))).bottom, screen.bottom);
  });

  // Rule 16: the floating button of the screen
  testWidgets('should show the floating action button when given', (tester) async {
    await pumpApp(
      tester,
      const AppScaffold(
        body: Text('conteúdo'),
        floatingActionButton: SizedBox(key: Key('fab'), width: 56, height: 56),
      ),
      container: ProviderContainer(),
    );

    expect(find.byKey(const Key('fab')), findsOneWidget);
    expect(tester.widget<Scaffold>(find.byKey(AppScaffoldKeys.scaffold)).floatingActionButton, isNotNull);
  });
}
