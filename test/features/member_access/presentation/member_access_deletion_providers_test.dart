import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_deletion_repository_impl.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/member_access_deletion_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

class _MockDataSource extends Mock implements MemberAccessRemoteDataSource {}

void main() {
  group('member access deletion providers', () {
    // REQ-033: the deletion is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(memberAccessDeletionRepositoryProvider), isA<MemberAccessDeletionRepositoryImpl>());
    });

    // REQ-033: the repository asks the data source of the graph
    test('should use the data source of the graph in the repository', () async {
      final remote = _MockDataSource();
      when(() => remote.deleteMine()).thenAnswer((_) async => MemberAccessDeletionOutcome.deleted);
      final container = ProviderContainer(overrides: [memberAccessRemoteDataSourceProvider.overrideWithValue(remote)]);
      addTearDown(container.dispose);

      await container.read(memberAccessDeletionRepositoryProvider).deleteMine();

      verify(() => remote.deleteMine()).called(1);
    });

    // REQ-033: the use case deletes the access through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeMemberAccessDeletionRepository();
      final container = ProviderContainer(
        overrides: [memberAccessDeletionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      await container.read(deleteMyMemberAccessProvider)();

      expect(repository.calls, 1);
    });
  });
}
