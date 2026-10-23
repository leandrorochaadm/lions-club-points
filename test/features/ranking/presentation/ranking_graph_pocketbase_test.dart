import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/data/datasources/pocketbase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _MockClub extends Mock implements ClubRepository {}

/// Só o contrato antigo: não é `RankingSourceRepository`.
class _LegacyOnly extends Mock implements RankingRepository {}

Map<String, dynamic> _rec(String collection, Map<String, dynamic> data) => {
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  ...data,
};

Map<String, dynamic> _member(String id, String first, {bool active = true}) =>
    _rec('member', {'id': id, 'club': 'c1', 'first_name': first, 'last_name': 'Silva', 'active': active});

final _year = const LionsYear(2026);

FakePbHandler _server() => (call) {
  final path = call.uri.path;
  if (path == '/api/collections/member/records/m1') return FakePocketBase.json(_member('m1', 'Ana'));
  if (path == '/api/collections/member/records') {
    return FakePocketBase.json(
      FakePocketBase.listPage([
        _member('m1', 'Ana'),
        _member('m2', 'Bia'),
        _member('m3', 'Caio', active: false),
        _member('m4', 'Davi'),
      ]),
    );
  }
  if (path == '/api/collections/club_access/records') {
    return FakePocketBase.json(
      FakePocketBase.listPage([
        _rec('club_access', {
          'id': 'a1',
          'club': 'c1',
          'role': 'president',
          'member': 'm2',
          'user': 'u1',
          'expand': {
            'member': {'first_name': 'Bia', 'last_name': 'Silva'},
          },
        }),
      ]),
    );
  }
  if (path == '/api/collections/activity/records') {
    return FakePocketBase.json(
      FakePocketBase.listPage([
        _rec('activity', {
          'id': 'act1',
          'club': 'c1',
          'activity_type': 't1',
          'name': 'Reunião',
          'date': '2026-08-10 00:00:00.000Z',
          'points': 5,
          'lions_year': 2026,
          'expand': {
            'activity_type': {'name': 'Reunião'},
          },
        }),
      ]),
    );
  }
  if (path == '/api/collections/attendance/records') {
    return FakePocketBase.json(
      FakePocketBase.listPage([
        _rec('attendance', {'id': 'p1', 'activity': 'act1', 'member': 'm1'}),
        _rec('attendance', {'id': 'p2', 'activity': 'act1', 'member': 'm3'}),
      ]),
    );
  }
  return FakePocketBase.json(FakePocketBase.listPage(const []));
};

void main() {
  test('wiring: PocketBase datasource, source repository and compute are present', () {
    final container = ProviderContainer(
      overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
    );
    addTearDown(container.dispose);

    expect(container.read(rankingRemoteDataSourceProvider), isA<PocketBaseRankingRemoteDataSource>());
    expect(container.read(rankingSourceRepositoryProvider), isA<RankingRepositoryImpl>());
    expect(container.read(computeScoresProvider), isNotNull);
  });

  test('a repository without the new contract leaves source and compute null', () {
    final container = ProviderContainer(
      overrides: [rankingRepositoryProvider.overrideWithValue(_LegacyOnly())],
    );
    addTearDown(container.dispose);

    expect(container.read(rankingSourceRepositoryProvider), isNull);
    expect(container.read(computeScoresProvider), isNull);
  });

  group('with the fake server', () {
    late FakePocketBase fake;
    late ProviderContainer container;

    setUp(() {
      fake = FakePocketBase(onRequest: _server());
      final club = _MockClub();
      when(() => club.yearStatus(any(), any())).thenAnswer((_) async => Result.success(YearStatus.open(_year)));
      when(() => club.yearsWithActivity(any())).thenAnswer((_) async => Result.success([_year]));
      container = ProviderContainer(
        overrides: [
          pocketBaseProvider.overrideWithValue(fake.client),
          supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
          clubRepositoryProvider.overrideWithValue(club),
          nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
        ],
      );
      addTearDown(container.dispose);
    });

    setUpAll(() => registerFallbackValue(const LionsYear(2026)));

    test('clubRanking computes positions without the officer and the inactive member', () async {
      final ranking = await container.read(clubRankingProvider('c1', _year).future);

      expect(ranking.entries.map((e) => e.memberId), ['m1', 'm4']);
      expect(ranking.entries.map((e) => e.position), [1, 2]);
      expect(ranking.entries.first.points, 5);
      expect(fake.calls.where((c) => c.uri.path.contains('club_ranking')), isEmpty);
    });

    test('memberStatement reads the member record and builds the entries', () async {
      final statement = await container.read(memberStatementProvider('m1', _year).future);

      expect(statement.memberName, 'Ana Silva');
      expect(statement.entries, hasLength(1));
      expect(fake.calls.any((c) => c.method == 'GET' && c.uri.path == '/api/collections/member/records/m1'), isTrue);
    });
  });
}
