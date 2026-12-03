import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_repository_impl.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/member_access_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('member access providers', () {
    ProviderContainer containerWith(FakeMemberAccessRepository repository) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [memberAccessRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(myMemberAccessProvider, (_, _) {});
      return container;
    }

    // REQ-001: reading the own access is wired from the Supabase client up to the repository
    test('should wire the data source and repository to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(memberAccessRemoteDataSourceProvider), isA<MemberAccessRemoteDataSource>());
      expect(container.read(memberAccessRepositoryProvider), isA<MemberAccessRepositoryImpl>());
    });

    // REQ-001: João reads his own access with member, name, Club, slug and WhatsApp
    test('should expose the own access', () async {
      final access = MemberAccess(
        id: 'a1',
        clubId: 'club-modelo',
        memberId: 'm1',
        whatsApp: '69999990001',
        createdAt: DateTime.utc(2026, 12, 3, 23),
        clubName: 'Lions Clube Modelo',
        clubSlug: 'modelo',
        memberName: 'João Silva',
      );
      final repository = FakeMemberAccessRepository()..mineResult = Result.success(access);

      final result = await containerWith(repository).read(myMemberAccessProvider.future);

      expect(result, access);
      expect(repository.calls, 1);
    });

    // REQ-001: a board account has no member access: the provider gives null
    test('should expose null', () async {
      expect(await containerWith(FakeMemberAccessRepository()).read(myMemberAccessProvider.future), isNull);
    });

    // REQ-001: when the own access cannot be read the provider is in error with the failure
    test('should surface the failure', () async {
      final repository = FakeMemberAccessRepository()..mineResult = const Result.failure(NetworkFailure());
      final container = containerWith(repository);

      await expectLater(container.read(myMemberAccessProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(myMemberAccessProvider), isA<AsyncError<MemberAccess?>>());
      expect(container.read(myMemberAccessProvider).error, isA<NetworkFailure>());
    });
  });
}
