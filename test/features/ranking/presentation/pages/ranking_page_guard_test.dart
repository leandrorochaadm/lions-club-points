import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

import '../../../../helpers/screen_guard.dart';

const _year = LionsYear(2026);
const _slug = 'modelo-7k2m';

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

const _myAccess = ClubAccess(
  id: 'ac1',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'oficial',
  memberName: 'Ana Dirigente',
  authUserId: 'u1',
);

class _FakeAuth implements AuthRepository {
  @override
  bool get sawOfficerNotice => true;

  @override
  Future<Result<void>> markOfficerNoticeSeen() async => const Result<void>.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

Ranking _ranking() => Ranking.from(year: _year, scores: _scores, status: YearStatus.open(_year), hasActivity: true);

ProviderContainer _publicContainer() => ProviderContainer(
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    isSignedInProvider.overrideWithValue(false),
    publicClubProvider(_slug).overrideWith((ref) => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) => [_year]),
    publicRankingProvider(_slug, _year).overrideWith((ref) => _ranking()),
  ],
);

ProviderContainer _boardContainer() => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) => _myAccess),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    currentClubProvider.overrideWith((ref) => _club),
    clubYearsProvider(_club.id).overrideWith((ref) => [_year]),
    clubRankingProvider(_club.id, _year).overrideWith((ref) => _ranking()),
    activityTypeRepositoryProvider.overrideWithValue(_FakeActivityTypeRepository()),
    activityRepositoryProvider.overrideWithValue(_UnreachableActivityRepository()),
  ],
);

ProviderContainer _boardWithoutActivityContainer() => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth()),
    myClubAccessProvider(_club.id).overrideWith((ref) => _myAccess),
    nowProvider.overrideWithValue(DateTime(2026, 9, 10, 21, 14)),
    currentClubProvider.overrideWith((ref) => _club),
    clubYearsProvider(_club.id).overrideWith((ref) => [_year]),
    clubRankingProvider(_club.id, _year).overrideWith(
      (ref) => Ranking.from(year: _year, scores: _scores, status: YearStatus.open(_year), hasActivity: false),
    ),
    activityTypeRepositoryProvider.overrideWithValue(_FakeActivityTypeRepository()),
    activityRepositoryProvider.overrideWithValue(_UnreachableActivityRepository()),
  ],
);

class _FakeActivityTypeRepository implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success([
    ActivityType(
      id: 't1',
      clubId: 'c1',
      name: 'Reunião ordinária',
      defaultPoints: 10,
    ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _UnreachableActivityRepository implements ActivityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

void main() {
  testWidgets('public ranking screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const PublicRankingPage(slug: _slug, year: _year),
      container: _publicContainer,
    );
  });

  testWidgets('board ranking screen guards', (tester) async {
    await expectScreenGuards(tester, build: () => const ClubRankingPage(), container: _boardContainer);
  });

  testWidgets('board ranking screen guards with the new meeting nudge', (tester) async {
    await expectScreenGuards(tester, build: () => const ClubRankingPage(), container: _boardWithoutActivityContainer);
  });
}
