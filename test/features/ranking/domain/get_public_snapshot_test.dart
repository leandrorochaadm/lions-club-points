import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_public_snapshot.dart';
import 'package:mocktail/mocktail.dart';

class _MockSnapshots extends Mock implements PublicSnapshotRepository {}

class _MockRanking extends Mock implements RankingRepository {}

const _year = LionsYear(2026);
const _statement = Statement(memberId: 'a', memberName: 'Ana', year: _year, entries: [], position: 1);
const _table = PointsTable(rows: [PointsTableRow(name: 'R', points: 1)]);

void main() {
  late _MockSnapshots snapshots;
  late _MockRanking ranking;

  setUpAll(() => registerFallbackValue(_year));

  setUp(() {
    snapshots = _MockSnapshots();
    ranking = _MockRanking();
  });

  group('with snapshots', () {
    late GetPublicSnapshot usecase;

    setUp(() => usecase = GetPublicSnapshot(ranking, snapshots: snapshots));

    test('statement is read from public_year', () async {
      when(() => snapshots.publicYear('s', _year)).thenAnswer(
        (_) async => Result.success(
          PublicYearSnapshot(
            clubId: 'c1',
            year: _year,
            status: YearStatus.open(_year),
            scores: const [],
            statements: const {'a': _statement},
          ),
        ),
      );

      final result = await usecase.statement(slug: 's', year: _year, memberId: 'a');

      expect(result.valueOrNull, _statement);
      verifyNever(
        () => ranking.publicStatement(
          slug: any(named: 'slug'),
          year: any(named: 'year'),
          memberId: any(named: 'memberId'),
        ),
      );
    });

    test('statement of someone outside the snapshot is NotFound', () async {
      when(() => snapshots.publicYear('s', _year)).thenAnswer(
        (_) async => Result.success(
          PublicYearSnapshot(
            clubId: 'c1',
            year: _year,
            status: YearStatus.open(_year),
            scores: const [],
            statements: const {},
          ),
        ),
      );

      expect(
        (await usecase.statement(slug: 's', year: _year, memberId: 'a')).failureOrNull,
        const NotFound('este extrato'),
      );
    });

    test('missing year snapshot and read failure', () async {
      when(() => snapshots.publicYear('s', _year)).thenAnswer((_) async => const Result.success(null));
      expect(
        (await usecase.statement(slug: 's', year: _year, memberId: 'a')).failureOrNull,
        const NotFound('este extrato'),
      );

      when(() => snapshots.publicYear('s', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));
      expect(
        (await usecase.statement(slug: 's', year: _year, memberId: 'a')).failureOrNull,
        const NetworkFailure(),
      );
    });

    test('pointsTable comes from public_club, NotFound when absent', () async {
      when(() => snapshots.publicClub('s')).thenAnswer(
        (_) async => const Result.success(PublicClubSnapshot(clubId: 'c1', name: 'M', pointsTable: _table, years: [])),
      );
      expect((await usecase.pointsTable('s')).valueOrNull, _table);

      when(() => snapshots.publicClub('s')).thenAnswer((_) async => const Result.success(null));
      expect((await usecase.pointsTable('s')).failureOrNull, const NotFound('este clube'));

      when(() => snapshots.publicClub('s')).thenAnswer((_) async => const Result.failure(NetworkFailure()));
      expect((await usecase.pointsTable('s')).failureOrNull, const NetworkFailure());
    });
  });

  test('without snapshots it falls back to the legacy reads', () async {
    final usecase = GetPublicSnapshot(ranking);
    when(() => ranking.publicPointsTable('s')).thenAnswer((_) async => const Result.success(_table));
    when(
      () => ranking.publicStatement(slug: 's', year: _year, memberId: 'a'),
    ).thenAnswer((_) async => const Result.success(_statement));

    expect((await usecase.pointsTable('s')).valueOrNull, _table);
    expect((await usecase.statement(slug: 's', year: _year, memberId: 'a')).valueOrNull, _statement);
  });
}
