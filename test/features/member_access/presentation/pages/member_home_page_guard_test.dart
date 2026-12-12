import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_home_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/screen_guard.dart';

final _now = DateTime(2026, 12, 3);
const _slug = 'modelo-7k2m';
final _year = LionsYear.fromDate(_now);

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
final _statement = Statement(
  memberId: 'm1',
  memberName: 'João Silva',
  year: _year,
  position: 1,
  entries: [
    for (var index = 1; index <= 15; index++)
      StatementEntry(date: DateTime(2026, 8, index), label: 'Reunião ordinária $index', points: 10),
  ],
);

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(_now),
      memberAccessRepositoryProvider.overrideWithValue(
        FakeMemberAccessRepository()..mineResult = Result.success(_access),
      ),
      publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement),
    ],
  );
  // Starts loading the access right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(myMemberAccessProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('member home screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MemberHomePage(),
      container: _container,
      // The header of the home has a living background.
      hasAmbientLoop: true,
    );
  });
}
