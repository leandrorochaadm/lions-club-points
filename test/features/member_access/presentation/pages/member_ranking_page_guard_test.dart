import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_ranking_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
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

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

/// A long enough list to scroll with 200% text.
final _scores = [
  for (var index = 1; index <= 12; index++)
    MemberScore(memberId: 'm$index', fullName: 'Associado $index', points: 120 - index, participations: 12),
];

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    nowProvider.overrideWithValue(_now),
    memberAccessRepositoryProvider.overrideWithValue(
      FakeMemberAccessRepository()..mineResult = Result.success(_access),
    ),
    isSignedInProvider.overrideWithValue(false),
    publicClubProvider(_slug).overrideWith((ref) => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) => [_year]),
    publicRankingProvider(_slug, _year).overrideWith(
      (ref) => Ranking.from(year: _year, scores: _scores, status: YearStatus.open(_year), hasActivity: true),
    ),
  ],
);

void main() {
  testWidgets('member ranking screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MemberRankingPage(),
      container: _container,
    );
  });
}
