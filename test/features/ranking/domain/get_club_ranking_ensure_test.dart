import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/telemetry_hooks.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/get_club_ranking.dart';
import 'package:mocktail/mocktail.dart';

class _MockRanking extends Mock implements RankingRepository {}

class _MockClub extends Mock implements ClubRepository {}

class _Ensurer implements PublicSnapshotEnsurer {
  final calls = <(String, LionsYear)>[];
  Result<void> result = const Result.success(null);
  bool throws = false;

  @override
  Future<Result<void>> ensure(Club club, LionsYear year) async {
    calls.add((club.id, year));
    if (throws) throw StateError('boom');
    return result;
  }
}

const _club = Club(
  id: 'c1',
  name: 'Lions X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-x',
);
const _year = LionsYear(2026);

void main() {
  late _MockRanking ranking;
  late _MockClub club;
  late _Ensurer ensurer;
  late List<Object> reported;
  final previous = reportUnexpected;

  setUpAll(() => registerFallbackValue(_year));

  setUp(() {
    ranking = _MockRanking();
    club = _MockClub();
    ensurer = _Ensurer();
    reported = [];
    reportUnexpected = (error, stack) => reported.add(error);
    when(() => ranking.scores('c1', _year)).thenAnswer((_) async => const Result.success([]));
    when(() => club.yearStatus('c1', _year)).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
    when(() => club.yearsWithActivity('c1')).thenAnswer((_) async => const Result.success([_year]));
    when(() => club.currentClub()).thenAnswer((_) async => const Result.success(_club));
  });
  tearDown(() => reportUnexpected = previous);

  GetClubRanking build({bool withEnsurer = true}) =>
      GetClubRanking(ranking, club, ensurer: withEnsurer ? ensurer : null);

  test('byClub should ensure the snapshot', () async {
    final result = await build().byClub('c1', _year);

    expect(result.isSuccess, isTrue);
    expect(ensurer.calls, [('c1', _year)]);
  });

  test('byClub should ignore ensure failure', () async {
    ensurer.result = const Result.failure(NetworkFailure());
    expect((await build().byClub('c1', _year)).isSuccess, isTrue);

    ensurer.throws = true;
    expect((await build().byClub('c1', _year)).isSuccess, isTrue);
    expect(reported, hasLength(1));
  });

  test('byClub should return ranking failure', () async {
    when(() => ranking.scores('c1', _year)).thenAnswer((_) async => const Result.failure(NetworkFailure()));

    expect(await build().byClub('c1', _year), isA<Failed<dynamic>>());
    expect(ensurer.calls, hasLength(1));
  });

  test('byClub should skip ensure without matching club', () async {
    when(() => club.currentClub()).thenAnswer((_) async => const Result.failure(NoClubForAccount()));
    expect((await build().byClub('c1', _year)).isSuccess, isTrue);

    when(() => club.currentClub()).thenAnswer((_) async => Result.success(_club.copyWith(id: 'c2')));
    expect((await build().byClub('c1', _year)).isSuccess, isTrue);

    expect(ensurer.calls, isEmpty);
  });

  test('byClub without ensurer should not ensure', () async {
    expect((await build(withEnsurer: false).byClub('c1', _year)).isSuccess, isTrue);

    verifyNever(() => club.currentClub());
    expect(ensurer.calls, isEmpty);
  });
}
