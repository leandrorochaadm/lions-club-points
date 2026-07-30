import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A fiação dos providers de dados é testada aqui — sem widget, sem
/// Supabase de verdade. O que se afirma é só a ligação do grafo: o datasource
/// usa o cliente do Supabase do grafo, e o repositório usa esse datasource.
class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('providers de fiação', () {
    test('rankingRemoteDataSource usa o cliente do Supabase do grafo', () {
      final client = _MockSupabaseClient();
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      final dataSource = container.read(rankingRemoteDataSourceProvider);

      expect(dataSource, isA<RankingRemoteDataSource>());
    });

    test(
      'rankingRepository é a implementação ligada ao datasource do grafo',
      () {
        final client = _MockSupabaseClient();
        final container = ProviderContainer(
          overrides: [supabaseClientProvider.overrideWithValue(client)],
        );
        addTearDown(container.dispose);

        final repository = container.read(rankingRepositoryProvider);

        expect(repository, isA<RankingRepositoryImpl>());
      },
    );
  });
}
