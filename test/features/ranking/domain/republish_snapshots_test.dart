import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/publish_public_snapshot.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/republish_snapshots.dart';
import 'package:mocktail/mocktail.dart';

class _MockDirectory extends Mock implements ClubDirectoryRepository {}

class _MockClub extends Mock implements ClubRepository {}

class _MockPublish extends Mock implements PublishPublicSnapshot {}

class _MockPublicView extends Mock implements PublicSnapshotRepository {}

Club _club(String id, {DateTime? blockedAt}) => Club(
  id: id,
  name: 'Clube $id',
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
  slug: 's-$id',
  blockedAt: blockedAt,
);

const _y2025 = LionsYear(2025);
const _y2026 = LionsYear(2026);
const _networkFailure = NetworkFailure();

const _publicClubSnapshot = PublicClubSnapshot(
  clubId: 'c',
  name: 'M',
  pointsTable: PointsTable(rows: []),
  years: [],
);

final _publicYearSnapshot = PublicYearSnapshot(
  clubId: 'c',
  year: _y2026,
  status: YearStatus.open(_y2026),
  scores: const [],
  statements: const {},
);

void main() {
  late _MockDirectory directory;
  late _MockClub clubRepo;
  late _MockPublish publish;
  late _MockPublicView publicView;
  var now = DateTime(2026, 9, 10);

  RepublishSnapshots build() => RepublishSnapshots(
    directory: directory,
    club: clubRepo,
    publish: publish,
    publicView: publicView,
    now: () => now,
  );

  setUpAll(() {
    registerFallbackValue(_club('fallback'));
    registerFallbackValue(_y2026);
  });

  setUp(() {
    directory = _MockDirectory();
    clubRepo = _MockClub();
    publish = _MockPublish();
    publicView = _MockPublicView();
    now = DateTime(2026, 9, 10);
    when(() => publish.call(any(), any())).thenAnswer((_) async => const Result.success(null));
  });

  void stubClubs(List<Club> clubs) => when(() => directory.allClubs()).thenAnswer((_) async => Result.success(clubs));

  void stubYears(String id, Result<List<LionsYear>> result) =>
      when(() => clubRepo.yearsWithActivity(id)).thenAnswer((_) async => result);

  void stubPublicClub(String slug, {required bool hit}) => when(
    () => publicView.publicClub(slug),
  ).thenAnswer((_) async => Result.success(hit ? _publicClubSnapshot : null));

  void stubPublicYear({required bool hit}) => when(
    () => publicView.publicYear(any(), any()),
  ).thenAnswer((_) async => Result.success(hit ? _publicYearSnapshot : null));

  group('plan', () {
    test('should return an empty plan when there are no clubs', () async {
      stubClubs([]);
      final result = await build().plan();
      expect(result.valueOrNull, isEmpty);
      verifyNever(() => clubRepo.yearsWithActivity(any()));
    });

    test('should return the failure when listing clubs fails', () async {
      when(() => directory.allClubs()).thenAnswer((_) async => const Result.failure(_networkFailure));
      final result = await build().plan();
      expect(result.failureOrNull, _networkFailure);
      verifyNever(() => clubRepo.yearsWithActivity(any()));
    });

    test('should add the current year when the club has no activity', () async {
      stubClubs([_club('a')]);
      stubYears('a', const Result.success([]));
      final targets = (await build().plan()).valueOrNull!;
      expect(targets.single.years, [_y2026]);
      expect(targets.single.isReady, isTrue);
    });

    test('should not duplicate the current year', () async {
      stubClubs([_club('a')]);
      stubYears('a', const Result.success([_y2026, _y2025]));
      final targets = (await build().plan()).valueOrNull!;
      expect(targets.single.years, [_y2026, _y2025]);
    });

    test('should keep years returned by yearsWithActivity', () async {
      stubClubs([_club('a')]);
      stubYears('a', const Result.success([LionsYear(2024)]));
      final targets = (await build().plan()).valueOrNull!;
      expect(targets.single.years, [_y2026, const LionsYear(2024)]);
    });

    test('should derive the current year from now on both sides of July 1st', () async {
      stubClubs([_club('a')]);
      stubYears('a', const Result.success([]));
      now = DateTime(2026, 6, 30);
      expect((await build().plan()).valueOrNull!.single.years, [_y2025]);
      now = DateTime(2026, 7, 1);
      expect((await build().plan()).valueOrNull!.single.years, [_y2026]);
    });

    test('should keep planning other clubs when one read fails', () async {
      stubClubs([_club('a'), _club('b')]);
      stubYears('a', const Result.failure(_networkFailure));
      stubYears('b', const Result.success([]));
      final targets = (await build().plan()).valueOrNull!;
      expect(targets.first.failure, _networkFailure);
      expect(targets.first.isReady, isFalse);
      expect(targets.first.years, isEmpty);
      expect(targets.last.isReady, isTrue);
    });
  });

  group('publishAll', () {
    test('should publish every year of every ready target in order', () async {
      final a = _club('a');
      final b = _club('b');
      final calls = <String>[];
      when(() => publish.call(any(), any())).thenAnswer((invocation) async {
        calls.add(
          '${(invocation.positionalArguments[0] as Club).id}-${(invocation.positionalArguments[1] as LionsYear).startYear}',
        );
        return const Result.success(null);
      });
      final outcomes = await build().publishAll([
        SnapshotTarget(club: a, years: const [_y2026, _y2025]),
        SnapshotTarget(club: b, years: const [_y2026, _y2025]),
        SnapshotTarget(club: _club('c'), years: const [], failure: _networkFailure),
      ]);
      expect(calls, ['a-2026', 'a-2025', 'b-2026', 'b-2025']);
      expect(outcomes.every((o) => o.isSuccess), isTrue);
      expect(outcomes, hasLength(4));
    });

    test('should continue after a failed publication', () async {
      final a = _club('a');
      when(() => publish.call(any(), _y2026)).thenAnswer((_) async => const Result.failure(_networkFailure));
      final outcomes = await build().publishAll([
        SnapshotTarget(club: a, years: const [_y2026, _y2025]),
      ]);
      expect(outcomes.first.failure, _networkFailure);
      expect(outcomes.first.isSuccess, isFalse);
      expect(outcomes.last.isSuccess, isTrue);
      verify(() => publish.call(any(), _y2025)).called(1);
    });
  });

  group('verify', () {
    test('should report visible for every year of an active club', () async {
      final a = _club('a');
      stubPublicClub('s-a', hit: true);
      stubPublicYear(hit: true);
      final items = await build().verify([
        SnapshotTarget(club: a, years: const [_y2026, _y2025]),
      ]);
      expect(items.map((i) => i.check), [SnapshotCheck.visible, SnapshotCheck.visible]);
      expect(items.every((i) => i.isOk), isTrue);
    });

    test('should publish blocked clubs and expect them hidden', () async {
      final a = _club('a', blockedAt: DateTime(2026));
      stubPublicClub('s-a', hit: false);
      final items = await build().verify([
        SnapshotTarget(club: a, years: const [_y2026]),
      ]);
      expect(items.single.check, SnapshotCheck.hiddenBlocked);
      expect(items.single.isOk, isTrue);
      verifyNever(() => publicView.publicYear(any(), any()));
    });

    test('should flag a blocked club visible to anonymous', () async {
      final a = _club('a', blockedAt: DateTime(2026));
      stubPublicClub('s-a', hit: true);
      final items = await build().verify([
        SnapshotTarget(club: a, years: const [_y2026]),
      ]);
      expect(items.single.check, SnapshotCheck.visibleWhileBlocked);
      expect(items.single.isOk, isFalse);
    });

    test('should report missingClub and skip its years', () async {
      stubPublicClub('s-a', hit: false);
      final items = await build().verify([
        SnapshotTarget(club: _club('a'), years: const [_y2026]),
      ]);
      expect(items.single.check, SnapshotCheck.missingClub);
      verifyNever(() => publicView.publicYear(any(), any()));
    });

    test('should report missingYear', () async {
      stubPublicClub('s-a', hit: true);
      stubPublicYear(hit: false);
      final items = await build().verify([
        SnapshotTarget(club: _club('a'), years: const [_y2026]),
      ]);
      expect(items.single.check, SnapshotCheck.missingYear);
      expect(items.single.year, _y2026);
    });

    test('should report failed when the anonymous read fails', () async {
      when(() => publicView.publicClub(any())).thenAnswer((_) async => const Result.failure(_networkFailure));
      final items = await build().verify([
        SnapshotTarget(club: _club('a'), years: const [_y2026]),
      ]);
      expect(items.single.check, SnapshotCheck.failed);
      expect(items.single.failure, _networkFailure);
    });

    test('should skip targets that are not ready', () async {
      final items = await build().verify([
        SnapshotTarget(club: _club('a'), years: const [], failure: _networkFailure),
      ]);
      expect(items, isEmpty);
      verifyNever(() => publicView.publicClub(any()));
    });
  });
}
