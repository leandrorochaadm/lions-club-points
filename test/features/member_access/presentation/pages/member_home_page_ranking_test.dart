import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_home_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/pump_ambient.dart';
import '../../../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: 'ji-parana',
  memberName: 'João Silva',
);

final _statement = Statement(
  memberId: 'm1',
  memberName: 'João Silva',
  year: _year,
  entries: [StatementEntry(date: DateTime(2026, 8, 5), label: 'Reunião', points: 120)],
);

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberAccessRepositoryProvider.overrideWithValue(
      FakeMemberAccessRepository()..mineResult = Result.success(_access),
    ),
    publicMemberStatementProvider('ji-parana', _year, 'm1').overrideWith((ref) async => _statement),
    nowProvider.overrideWithValue(_now),
  ],
);

void main() {
  // REQ-076: João, signed in, opens his club's ranking of the current year from his home screen
  // (where the You card shows his position)
  testWidgets('should open the current year ranking of my club from the member home', (tester) async {
    await pumpAppWithRouter(
      tester,
      const MemberHomePage(),
      container: _container(),
      destinations: [Routes.publicRanking],
    );
    await pumpAmbient(tester);

    final action = find.byKey(MemberHomeKeys.ranking);
    await tester.ensureVisible(action);
    await pumpAmbient(tester);
    await tester.tap(action);
    await pumpAmbient(tester);

    expect(find.text('destino: /c/ji-parana/2026-2027'), findsOneWidget);
  });
}
