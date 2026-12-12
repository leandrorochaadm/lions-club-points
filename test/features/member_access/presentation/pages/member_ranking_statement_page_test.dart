import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_statement_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 3);

/// Access whose club has no public address.
final _accessWithoutSlug = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  memberName: 'João Silva',
);

ProviderContainer _container(FakeMemberAccessRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [nowProvider.overrideWithValue(_now), memberAccessRepositoryProvider.overrideWithValue(repository)],
);

void main() {
  group('member ranking statement page', () {
    // REQ-088: without access, or without the club address, the statement says the access was not found
    testWidgets('should show no access instead of a blank screen when the member has no access', (tester) async {
      for (final access in [null, _accessWithoutSlug]) {
        final repository = FakeMemberAccessRepository()..mineResult = Result<MemberAccess?>.success(access);
        await tester.pumpWidget(const SizedBox.shrink());

        await pumpApp(tester, const MemberRankingStatementPage(memberId: 'm2'), container: _container(repository));
        await tester.pumpAndSettle();

        expect(find.byType(StatementPage), findsNothing);
        expect(find.text('Acesso não encontrado'), findsOneWidget);
        expect(find.text('Fale com a diretoria do seu clube.'), findsOneWidget);
      }
    });
  });
}
