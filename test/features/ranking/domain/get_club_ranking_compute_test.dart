import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:mocktail/mocktail.dart';

class _MockRanking extends Mock implements RankingRepository {}

class _MockClub extends Mock implements ClubRepository {}

class _MockCompute extends Mock implements ComputeScores {}

const _year = LionsYear(2026);
const _scores = [MemberScore(memberId: 'a', fullName: 'Ana Costa', points: 9, participations: 3)];

void main() {
  late _MockRanking ranking;
  late _MockClub club;
  late _MockCompute compute;

  setUpAll(() => registerFallbackValue(_year));

  setUp(() {
    ranking = _MockRanking();
    club = _MockClub();
    compute = _MockCompute();
    when(() => club.yearStatus(any(), any())).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
    when(() => club.yearsWithActivity(any())).thenAnswer((_) async => const Result.success([_year]));
  });

  test('byClub uses compute and never the legacy scores', () async {
    when(() => compute.scores('c1', _year)).thenAnswer((_) async => const Result.success(_scores));
    final result = await GetClubRanking(ranking, club, compute: compute).byClub('c1', _year);

    expect(result.valueOrNull, isNotNull);
    verify(() => compute.scores('c1', _year)).called(1);
    verifyNever(() => ranking.scores(any(), any()));
  });

  test('a compute failure fails the whole ranking', () async {
    when(() => compute.scores('c1', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));
    final result = await GetClubRanking(ranking, club, compute: compute).byClub('c1', _year);

    expect(result.failureOrNull, const NetworkFailure());
  });

  test('bySlug keeps using the public read', () async {
    when(() => ranking.publicScores('s', _year)).thenAnswer((_) async => const Result.success(_scores));
    when(() => club.publicYearStatus('s', _year)).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
    when(() => club.publicYearsWithActivity('s')).thenAnswer((_) async => const Result.success([_year]));
    await GetClubRanking(ranking, club, compute: compute).bySlug('s', _year);

    verify(() => ranking.publicScores('s', _year)).called(1);
    verifyNever(() => compute.scores(any(), any()));
  });
}
