import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_history_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_error.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_history_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

final _entry = AccessLinkHistoryEntry(
  link: AccessLink(
    id: 'l-used',
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: DateTime.utc(2026, 12, 3, 11),
    usedAt: DateTime.utc(2026, 12, 3, 12),
    usedWhatsApp: '69977770009',
  ),
  holdsAccess: true,
);

ProviderContainer _container(FakeAccessLinkHistoryRepository repository) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [accessLinkHistoryRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('access link history providers', () {
    // REQ-050: the history is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(accessLinkHistoryRepositoryProvider), isA<AccessLinkHistoryRepositoryImpl>());
    });

    // REQ-050: João's links are read through the repository of the graph
    test('should list the member links from the overridden repository', () async {
      final repository = FakeAccessLinkHistoryRepository()..historyResult = Result.success([_entry]);
      final container = _container(repository);
      container.listen(accessLinkHistoryProvider('m-joao'), (_, _) {});

      expect(await container.read(accessLinkHistoryProvider('m-joao').future), [_entry]);
      expect(repository.requested, ['m-joao']);
    });

    // REQ-050: a failure to list reaches the screen as the error of the provider
    test('should expose a failure as the provider error', () async {
      final repository = FakeAccessLinkHistoryRepository()..historyResult = const Result.failure(NetworkFailure());
      final container = _container(repository);
      container.listen(accessLinkHistoryProvider('m-joao'), (_, _) {});

      await expectLater(container.read(accessLinkHistoryProvider('m-joao').future), throwsA(isA<NetworkFailure>()));
    });

    // REQ-050: the use case removes the access through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeAccessLinkHistoryRepository();
      final container = _container(repository);

      final result = await container.read(removeMemberAccessProvider)(_entry);

      expect(result, const Success<AccessRemovalError?>(null));
      expect(repository.removed, ['l-used']);
    });
  });
}
