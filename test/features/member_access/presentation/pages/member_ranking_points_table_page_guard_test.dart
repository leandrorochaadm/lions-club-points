import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_points_table_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/screen_guard.dart';

final _now = DateTime(2026, 12, 3);
const _slug = 'modelo-7k2m';

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: _slug,
  memberName: 'João Silva',
);

/// A long enough list to scroll with 200% text.
final _rows = [
  for (var index = 1; index <= 15; index++) PointsTableRow(name: 'Atividade $index', points: 10 + index),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(_now),
      memberAccessRepositoryProvider.overrideWithValue(
        FakeMemberAccessRepository()..mineResult = Result.success(_access),
      ),
      publicPointsTableProvider(_slug).overrideWith((ref) async => PointsTable.from(_rows)),
    ],
  );
  // Starts loading the access right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(myMemberAccessProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('member ranking points table screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MemberRankingPointsTablePage(),
      container: _container,
    );
  });
}
