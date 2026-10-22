import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _LegacyOnly extends Mock implements RankingRepository {}

const _year = LionsYear(2026);

Map<String, dynamic> _rec(String collection, Map<String, dynamic> data) => {
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2026-01-01 00:00:00.000Z',
  'updated': '2026-01-01 00:00:00.000Z',
  ...data,
};

void main() {
  test('wiring: snapshot repository, reader and publisher are present', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
    addTearDown(container.dispose);

    expect(container.read(publicSnapshotRepositoryProvider), isNotNull);
    expect(container.read(publishPublicSnapshotProvider), isNotNull);
  });

  test('a legacy-only repository leaves the snapshot and publisher null', () {
    final container = ProviderContainer(overrides: [rankingRepositoryProvider.overrideWithValue(_LegacyOnly())]);
    addTearDown(container.dispose);

    expect(container.read(publicSnapshotRepositoryProvider), isNull);
    expect(container.read(publishPublicSnapshotProvider), isNull);
  });

  group('with the fake server', () {
    late FakePocketBase fake;
    late ProviderContainer container;

    setUp(() {
      fake = FakePocketBase(
        onRequest: (call) {
          if (call.uri.path.endsWith('public_club/records')) {
            return FakePocketBase.json(
              FakePocketBase.listPage([
                _rec('public_club', {
                  'club': 'c1',
                  'name': 'M',
                  'points_table': [
                    {'name': 'Reunião', 'points': 5},
                  ],
                  'years': [2026],
                }),
              ]),
            );
          }
          return FakePocketBase.json(
            FakePocketBase.listPage([
              _rec('public_year', {
                'club': 'c1',
                'lions_year': 2026,
                'scores': [
                  {'member_id': 'a', 'full_name': 'Ana', 'points': 5, 'participations': 1},
                ],
                'statements': {
                  'a': {
                    'member_name': 'Ana',
                    'position': 1,
                    'entries': [
                      {'entry_date': '2026-08-10T00:00:00.000Z', 'label': 'Reunião', 'points': 5},
                    ],
                  },
                },
              }),
            ]),
          );
        },
      );
      container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          pocketBaseProvider.overrideWithValue(fake.client),
          supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
        ],
      );
      addTearDown(container.dispose);
    });

    test('public statement, table and ranking come from the snapshot', () async {
      final statement = await container.read(publicMemberStatementProvider('s', _year, 'a').future);
      final table = await container.read(publicPointsTableProvider('s').future);

      expect(statement.position, 1);
      expect(table.rows.single.name, 'Reunião');
      expect(fake.calls.every((c) => c.uri.path.contains('public_')), isTrue);
    });

    test('a member outside the snapshot is NotFound', () async {
      final provider = publicMemberStatementProvider('s', _year, 'zz');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      await expectLater(container.read(provider.future), throwsA(const NotFound('este extrato')));
    });
  });
}
