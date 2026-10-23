import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements RankingRemoteDataSource {}

const _year = LionsYear(2026);

void main() {
  late _MockRemote remote;
  late RankingRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const PublicClubSnapshotModel(clubId: '', name: '', pointsTable: [], years: []));
    registerFallbackValue(
      const PublicYearSnapshotModel(
        clubId: '',
        lionsYear: 0,
        status: YearStatusModel(),
        scores: [],
        statements: {},
      ),
    );
  });

  setUp(() {
    remote = _MockRemote();
    repository = RankingRepositoryImpl(remote);
  });

  test('is a PublicSnapshotRepository', () {
    expect(repository, isA<PublicSnapshotRepository>());
  });

  test('publicClub converts the model, and null stays null', () async {
    when(() => remote.publicClub('s')).thenAnswer(
      (_) async => const PublicClubSnapshotModel(clubId: 'c1', name: 'M', pointsTable: [], years: [2026]),
    );
    expect((await repository.publicClub('s')).valueOrNull!.years, const [_year]);

    when(() => remote.publicClub('s')).thenAnswer((_) async => null);
    final result = await repository.publicClub('s');
    expect(result.failureOrNull, isNull);
    expect(result.valueOrNull, isNull);
  });

  test('publicYear passes the start year and converts', () async {
    when(() => remote.publicYear('s', 2026)).thenAnswer(
      (_) async => const PublicYearSnapshotModel(
        clubId: 'c1',
        lionsYear: 2026,
        status: YearStatusModel(),
        scores: [],
        statements: {},
      ),
    );

    expect((await repository.publicYear('s', _year)).valueOrNull!.year, _year);
  });

  test('a network error becomes NetworkFailure', () async {
    when(() => remote.publicClub('s')).thenThrow(const NetworkException());

    expect((await repository.publicClub('s')).failureOrNull, const NetworkFailure());
  });

  test('hasPublicYear passes through', () async {
    when(() => remote.hasPublicYear('c1', 2026)).thenAnswer((_) async => true);

    expect((await repository.hasPublicYear('c1', _year)).valueOrNull, isTrue);
  });

  test('savePublicSnapshot sends the converted models', () async {
    when(() => remote.savePublicSnapshot(any(), any())).thenAnswer((_) async {});

    final result = await repository.savePublicSnapshot(
      const PublicClubSnapshot(
        clubId: 'c1',
        name: 'M',
        pointsTable: PointsTable(rows: []),
        years: [_year],
      ),
      PublicYearSnapshot(
        clubId: 'c1',
        year: _year,
        status: YearStatus.open(_year),
        scores: const [],
        statements: const {},
      ),
    );

    expect(result.failureOrNull, isNull);
    final captured = verify(() => remote.savePublicSnapshot(captureAny(), captureAny())).captured;
    expect((captured[0] as PublicClubSnapshotModel).years, [2026]);
    expect((captured[1] as PublicYearSnapshotModel).lionsYear, 2026);
  });
}
