import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_shell.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppNavigationBar;

import '../../../../helpers/pump_app.dart';
import '../../../../helpers/screen_guard.dart';

const _tabKeys = [
  MemberShellKeys.ranking,
  MemberShellKeys.attendance,
  MemberShellKeys.statement,
  MemberShellKeys.profile,
];

final _icons = [AppIcons.ranking, AppIcons.calendarCheck, AppIcons.receipt, AppIcons.user];
final _outlinedIcons = [for (final icon in _icons) icon.regular];
final _filledIcons = [for (final icon in _icons) icon.fill];

const _body = Text('content');

Future<void> _pumpShell(WidgetTester tester, String location) async {
  await pumpApp(
    tester,
    MemberShell(location: location, child: _body),
    container: ProviderContainer(),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpShellWithRouter(WidgetTester tester, String location) async {
  await pumpAppWithRouter(
    tester,
    MemberShell(location: location, child: _body),
    container: ProviderContainer(),
    destinations: ['/associado', '/associado/ranking', '/associado/eventos', '/associado/perfil'],
  );
  await tester.pumpAndSettle();
}

AppNavigationBar _bar(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar));

void main() {
  group('member shell', () {
    // REQ-088: the bar shows Ranking, Presença, Extrato and Perfil, in this order, with the text always visible
    testWidgets('should show the 4 tabs in order', (tester) async {
      await _pumpShell(tester, '/associado');

      expect(find.text('content'), findsOneWidget);
      final destinations = _bar(tester).destinations;
      expect(destinations.map((destination) => destination.label), ['Ranking', 'Presença', 'Extrato', 'Perfil']);
      expect(destinations.map((destination) => destination.key), _tabKeys);
      for (final label in ['Ranking', 'Presença', 'Extrato', 'Perfil']) {
        expect(find.text(label), findsOneWidget);
      }
    });

    // REQ-088: the marked tab comes from the address, and only the marked one has the filled icon
    testWidgets('should mark the tab of the current location', (tester) async {
      const cases = {
        '/associado': 2,
        '/associado/presencas': 1,
        '/associado/perfil': 3,
        '/associado/perfil/meu-acesso': 3,
      };

      for (final MapEntry(key: location, value: marked) in cases.entries) {
        await tester.pumpWidget(const SizedBox.shrink());
        await _pumpShell(tester, location);

        expect(_bar(tester).selectedIndex, marked, reason: location);
        for (var index = 0; index < _tabKeys.length; index++) {
          expect(find.byIcon(_filledIcons[index]), index == marked ? findsOneWidget : findsNothing, reason: location);
          expect(find.byIcon(_outlinedIcons[index]), index == marked ? findsNothing : findsOneWidget, reason: location);
        }
      }
    });

    // REQ-088: each tab goes to its root
    testWidgets('should go to the root of each tab', (tester) async {
      await _pumpShellWithRouter(tester, '/associado');
      final router = GoRouter.of(tester.element(find.byKey(MemberShellKeys.bar)));
      final cases = {
        MemberShellKeys.ranking: '/associado/ranking',
        MemberShellKeys.attendance: '/associado/eventos',
        MemberShellKeys.statement: '/associado',
        MemberShellKeys.profile: '/associado/perfil',
      };

      for (final MapEntry(key: tab, value: path) in cases.entries) {
        router.go('/');
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(tab));
        await tester.pumpAndSettle();

        expect(find.text('destino: $path'), findsOneWidget);
      }
    });

    // REQ-088: tapping the marked tab, coming from the poll, goes back to the list of events
    testWidgets('should go to the tab root when tapping the marked tab', (tester) async {
      await _pumpShellWithRouter(tester, '/associado/eventos/a1/enquete');
      expect(_bar(tester).selectedIndex, 1);

      await tester.tap(find.byKey(MemberShellKeys.attendance));
      await tester.pumpAndSettle();

      expect(find.text('destino: /associado/eventos'), findsOneWidget);
    });

    testWidgets('should pass the screen guards', (tester) async {
      await expectScreenGuards(
        tester,
        build: () => const MemberShell(location: '/associado', child: _body),
        container: ProviderContainer.new,
      );
    });
  });
}
