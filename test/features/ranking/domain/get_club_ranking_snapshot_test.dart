import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:mocktail/mocktail.dart';

class _MockSnapshots extends Mock implements PublicSnapshotRepository {}

class _MockRanking extends Mock implements RankingRepository {}

class _MockClub extends Mock implements ClubRepository {}

const _year = LionsYear(2026);

PublicClubSnapshot _club({List<LionsYear> years = const [_year]}) => PublicClubSnapshot(
  clubId: 'c1',
  name: 'M',
  pointsTable: const PointsTable(rows: []),
  years: years,
);

PublicYearSnapshot _snapshot() => PublicYearSnapshot(
  clubId: 'c1',
  year: _year,
  status: YearStatus.open(_year),
  scores: const [MemberScore(memberId: 'a', fullName: 'Ana', points: 9, participations: 3)],
  statements: const {},
);

void main() {
  late _MockSnapshots snapshots;
  late _MockRanking ranking;
  late _MockClub club;
  late GetClubRanking usecase;

  setUpAll(() => registerFallbackValue(_year));

  setUp(() {
    snapshots = _MockSnapshots();
    ranking = _MockRanking();
    club = _MockClub();
    usecase = GetClubRanking(ranking, club, snapshots: snapshots);
  });

  test('bySlug builds the ranking from the snapshot and never uses the legacy reads', () async {
    when(() => snapshots.publicClub('s')).thenAnswer((_) async => Result.success(_club()));
    when(() => snapshots.publicYear('s', _year)).thenAnswer((_) async => Result.success(_snapshot()));

    final ranking_ = (await usecase.bySlug('s', _year)).valueOrNull!;

    expect(ranking_.entries.single.fullName, 'Ana');
    expect(ranking_.hasActivity, isTrue);
    verifyNever(() => ranking.publicScores(any(), any()));
    verifyNever(() => club.publicYearStatus(any(), any()));
    verifyNever(() => club.publicYearsWithActivity(any()));
  });

  test('no public_club means NotFound', () async {
    when(() => snapshots.publicClub('s')).thenAnswer((_) async => const Result.success(null));

    expect((await usecase.bySlug('s', _year)).failureOrNull, const NotFound('este clube'));
  });

  test('a published club without the year gives an open, empty ranking', () async {
    when(() => snapshots.publicClub('s')).thenAnswer((_) async => Result.success(_club(years: const [])));
    when(() => snapshots.publicYear('s', _year)).thenAnswer((_) async => const Result.success(null));

    final result = (await usecase.bySlug('s', _year)).valueOrNull!;

    expect(result.entries, isEmpty);
    expect(result.hasActivity, isFalse);
    expect(result.status.isClosed, isFalse);
  });

  test('failures from either read are returned', () async {
    when(() => snapshots.publicClub('s')).thenAnswer((_) async => const Result.failure(NetworkFailure()));
    expect((await usecase.bySlug('s', _year)).failureOrNull, const NetworkFailure());

    when(() => snapshots.publicClub('s')).thenAnswer((_) async => Result.success(_club()));
    when(() => snapshots.publicYear('s', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));
    expect((await usecase.bySlug('s', _year)).failureOrNull, const NetworkFailure());
  });
}
