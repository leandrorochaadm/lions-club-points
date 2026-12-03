import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club_lookup/data/datasources/club_lookup_remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/data/repositories/club_lookup_repository_impl.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';
import 'package:lions_club_points/features/club_lookup/presentation/providers/club_lookup_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _FakeClubLookupRepository implements ClubLookupRepository {
  _FakeClubLookupRepository(this.result);

  final Result<List<CityClub>> result;

  @override
  Future<Result<List<CityClub>>> clubsInCity(String cityIbgeCode) async => result;
}

ProviderContainer _containerWith(Result<List<CityClub>> result) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [clubLookupRepositoryProvider.overrideWithValue(_FakeClubLookupRepository(result))],
  );
  addTearDown(container.dispose);
  container.listen(cityClubsProvider('1100122'), (_, _) {});
  return container;
}

void main() {
  group('club lookup providers', () {
    // REQ-008: the club lookup is wired from the Supabase client up to the repository
    test('should wire the data source and repository to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(clubLookupRemoteDataSourceProvider), isA<ClubLookupRemoteDataSource>());
      expect(container.read(clubLookupRepositoryProvider), isA<ClubLookupRepositoryImpl>());
    });

    // REQ-008: Ji-Paraná with the clubs "Lions Clube Ji-Paraná Centro" and "Lions Clube de Ji-Paraná": 2 clubs, "Lions Clube de Ji-Paraná" first
    test('should return the city clubs sorted', () async {
      const centro = CityClub(id: 'c1', name: 'Lions Clube Ji-Paraná Centro');
      const deJiParana = CityClub(id: 'c2', name: 'Lions Clube de Ji-Paraná');
      final container = _containerWith(const Result.success([centro, deJiParana]));

      final clubs = await container.read(cityClubsProvider('1100122').future);

      expect(clubs, const [deJiParana, centro]);
    });

    // REQ-008: a failed club lookup is exposed to the screen as an error
    test('should expose the failure as an error', () async {
      final container = _containerWith(const Result.failure(NetworkFailure()));

      await expectLater(container.read(cityClubsProvider('1100122').future), throwsA(isA<NetworkFailure>()));

      final state = container.read(cityClubsProvider('1100122'));
      expect(state, isA<AsyncError<List<CityClub>>>());
      expect(state.error, isA<NetworkFailure>());
    });
  });
}
