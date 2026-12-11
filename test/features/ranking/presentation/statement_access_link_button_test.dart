import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/statement_view.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

const _statement = Statement(memberId: 'm1', memberName: 'Maria Silva', year: _year, position: null, entries: []);

void main() {
  group('StatementPage member actions menu', () {
    // REQ-047: the access link is an item of the member actions menu on the signed-in statement.
    testWidgets('should open the access link page from the private statement', (tester) async {
      await pumpAppWithRouter(
        tester,
        const StatementPage.private(memberId: 'm1', year: _year),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            memberStatementProvider('m1', _year).overrideWith((ref) async => _statement),
            // The club never arrives: the access link item does not wait for it.
            currentClubProvider.overrideWith((ref) => Completer<Club>().future),
          ],
        ),
        destinations: [Routes.memberAccessLink],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(MemberActionsMenuKeys.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MemberActionsMenuKeys.accessLinkItem));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/associados/m1/link-de-acesso'), findsOneWidget);
    });

    testWidgets('should show no actions menu on the public statement', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.public(memberId: 'm1', year: _year, slug: _slug),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement)],
        ),
      );
      await tester.pumpAndSettle();

      // The name is also in the app bar title, so look only at the statement body.
      expect(find.descendant(of: find.byType(StatementView), matching: find.text('Maria Silva')), findsOneWidget);
      expect(find.byKey(MemberActionsMenuKeys.menu), findsNothing);
    });

    testWidgets('should show the member actions menu on the signed-in statement', (tester) async {
      await pumpApp(
        tester,
        const StatementPage.private(memberId: 'm1', year: _year),
        container: _privateContainer(_statement),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(AppBar), matching: find.byKey(MemberActionsMenuKeys.menu)),
        findsOneWidget,
      );
    });

    // A phone with a notch and a gesture bar: the last line of the statement above the system area
    testWidgets('should keep the statement inside the safe area', (tester) async {
      final long = Statement(
        memberId: 'm1',
        memberName: 'Maria Silva',
        year: _year,
        position: null,
        entries: [
          for (var day = 1; day <= 25; day++)
            StatementEntry(date: DateTime(2026, 8, day), label: 'Reunião $day', points: 10),
        ],
      );
      await pumpApp(
        tester,
        const MediaQuery(
          data: MediaQueryData(size: Size(360, 780), padding: EdgeInsets.only(top: 47, bottom: 34)),
          child: StatementPage.private(memberId: 'm1', year: _year),
        ),
        container: _privateContainer(long),
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(find.text('Reunião 25'), find.byType(StatementView), const Offset(0, -300));
      await tester.drag(find.byType(StatementView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(tester.getRect(find.text('Reunião 25')).bottom, lessThanOrEqualTo(height - 34));
    });
  });
}

ProviderContainer _privateContainer(Statement statement) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberStatementProvider('m1', _year).overrideWith((ref) async => statement),
    currentClubProvider.overrideWith((ref) => Completer<Club>().future),
  ],
);
