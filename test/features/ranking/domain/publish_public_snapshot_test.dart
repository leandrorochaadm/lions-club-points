import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';
import 'package:mocktail/mocktail.dart';

class _MockSnapshots extends Mock implements PublicSnapshotRepository {}

class _MockCompute extends Mock implements ComputeScores {}

class _MockRanking extends Mock implements RankingRepository {}

class _MockClub extends Mock implements ClubRepository {}

const _year = LionsYear(2026);
const _past = LionsYear(2025);

const _club = Club(
  id: 'c1',
  name: 'Modelo',
  city: '',
  state: '',
  division: '',
  district: '',
  cnpj: '',
  address: '',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 's',
);

final _activity = Activity(
  id: 'x',
  clubId: 'c1',
  activityTypeId: 't',
  typeName: 'T',
  name: 'N',
  date: DateTime(2026, 8, 10),
  points: 5,
  canceledAt: DateTime(2026, 9),
);

void main() {
  late _MockSnapshots snapshots;
  late _MockCompute compute;
  late _MockRanking ranking;
  late _MockClub club;
  late PublishPublicSnapshot usecase;

  void stubOk({List<Activity> activities = const [], List<LionsYear> years = const [_past]}) {
    when(() => compute.scoredYear('c1', _year)).thenAnswer(
      (_) async => Result.success((
        scores: const <MemberScore>[],
        activities: activities,
        attendances: const [],
      )),
    );
    when(() => club.yearStatus('c1', _year)).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
    when(() => ranking.pointsTable('c1')).thenAnswer((_) async => const Result.success(PointsTable(rows: [])));
    when(() => club.yearsWithActivity('c1')).thenAnswer((_) async => Result.success(years));
    when(() => snapshots.savePublicSnapshot(any(), any())).thenAnswer((_) async => const Result.success(null));
  }

  setUpAll(() {
    registerFallbackValue(_year);
    registerFallbackValue(
      const PublicClubSnapshot(
        clubId: '',
        name: '',
        pointsTable: PointsTable(rows: []),
        years: [],
      ),
    );
    registerFallbackValue(
      PublicYearSnapshot(
        clubId: '',
        year: _year,
        status: YearStatus.open(_year),
        scores: const [],
        statements: const {},
      ),
    );
  });

  setUp(() {
    snapshots = _MockSnapshots();
    compute = _MockCompute();
    ranking = _MockRanking();
    club = _MockClub();
    usecase = PublishPublicSnapshot(snapshots: snapshots, compute: compute, ranking: ranking, club: club);
  });

  test('call saves club and year', () async {
    stubOk();
    final result = await usecase(_club, _year);

    expect(result.failureOrNull, isNull);
    final saved = verify(() => snapshots.savePublicSnapshot(captureAny(), captureAny())).captured;
    expect((saved[0] as PublicClubSnapshot).years, const [_past]);
    expect((saved[1] as PublicYearSnapshot).year, _year);
  });

  test('a year with only canceled activity enters the years list', () async {
    stubOk(activities: [_activity]);
    await usecase(_club, _year);

    final saved = verify(() => snapshots.savePublicSnapshot(captureAny(), captureAny())).captured;
    expect((saved[0] as PublicClubSnapshot).years, const [_year, _past]);
  });

  test('the first failure in the fixed order wins and nothing is saved', () async {
    stubOk();
    when(() => compute.scoredYear('c1', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));
    when(() => club.yearStatus('c1', _year)).thenAnswer((_) async => const Result.failure(NotFound('x')));

    final result = await usecase(_club, _year);

    expect(result.failureOrNull, const NetworkFailure());
    verifyNever(() => snapshots.savePublicSnapshot(any(), any()));
  });

  test('each read failure is returned', () async {
    stubOk();
    when(() => club.yearsWithActivity('c1')).thenAnswer((_) async => const Result.failure(NotFound('y')));
    expect((await usecase(_club, _year)).failureOrNull, const NotFound('y'));

    stubOk();
    when(() => ranking.pointsTable('c1')).thenAnswer((_) async => const Result.failure(NotFound('z')));
    expect((await usecase(_club, _year)).failureOrNull, const NotFound('z'));
    verifyNever(() => snapshots.savePublicSnapshot(any(), any()));
  });

  test('ensure skips when the year is already published', () async {
    when(() => snapshots.hasPublicYear('c1', _year)).thenAnswer((_) async => const Result.success(true));
    final result = await usecase.ensure(_club, _year);

    expect(result.failureOrNull, isNull);
    verifyNever(() => compute.scoredYear(any(), any()));
  });

  test('ensure publishes when the year is missing', () async {
    stubOk();
    when(() => snapshots.hasPublicYear('c1', _year)).thenAnswer((_) async => const Result.success(false));
    await usecase.ensure(_club, _year);

    verify(() => snapshots.savePublicSnapshot(any(), any())).called(1);
  });

  test('ensure returns the hasPublicYear failure', () async {
    when(() => snapshots.hasPublicYear('c1', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));

    expect((await usecase.ensure(_club, _year)).failureOrNull, const NetworkFailure());
    verifyNever(() => compute.scoredYear(any(), any()));
  });
}
