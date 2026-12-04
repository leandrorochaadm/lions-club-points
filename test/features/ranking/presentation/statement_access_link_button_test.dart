import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/statement_view.dart';

import '../../../helpers/pump_app.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

const _statement = Statement(memberId: 'm1', memberName: 'Maria Silva', year: _year, position: null, entries: []);

void main() {
  group('StatementPage access link button', () {
    testWidgets('should open the access link page from the private statement', (tester) async {
      await pumpAppWithRouter(
        tester,
        const StatementPage.private(memberId: 'm1', year: _year),
        container: ProviderContainer(
          retry: (_, _) => null,
          overrides: [memberStatementProvider('m1', _year).overrideWith((ref) async => _statement)],
        ),
        destinations: [Routes.memberAccessLink],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(AccessLinkKeys.statementButton));
      await tester.pumpAndSettle();

      expect(find.text('destino: /clube/associados/m1/link-de-acesso'), findsOneWidget);
    });

    testWidgets('should not show the access link button on the public statement', (tester) async {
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
      expect(find.byKey(AccessLinkKeys.statementButton), findsNothing);
    });
  });
}
