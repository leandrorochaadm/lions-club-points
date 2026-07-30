import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/members/data/datasources/member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/repositories/member_repository_impl.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('providers de fiação', () {
    test('memberRemoteDataSource usa o cliente do Supabase do grafo', () {
      final client = _MockSupabaseClient();
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      final dataSource = container.read(memberRemoteDataSourceProvider);

      expect(dataSource, isA<MemberRemoteDataSource>());
    });

    test(
      'memberRepository é a implementação ligada ao datasource do grafo',
      () {
        final client = _MockSupabaseClient();
        final container = ProviderContainer(
          overrides: [supabaseClientProvider.overrideWithValue(client)],
        );
        addTearDown(container.dispose);

        final repository = container.read(memberRepositoryProvider);

        expect(repository, isA<MemberRepositoryImpl>());
      },
    );
  });

  group('activeMembers', () {
    const members = [
      Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa'),
      Member(
        id: 'm2',
        clubId: 'c1',
        firstName: 'Pedro',
        lastName: 'Lima',
        active: false,
      ),
    ];

    test('só devolve quem está na disputa', () async {
      final container = ProviderContainer(
        overrides: [
          clubMembersProvider('c1').overrideWith((ref) async => members),
        ],
      );
      addTearDown(container.dispose);

      final active = await container.read(activeMembersProvider('c1').future);

      expect(active.map((member) => member.id), ['m1']);
    });
  });
}
