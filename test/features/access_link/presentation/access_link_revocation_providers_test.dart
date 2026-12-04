import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_revocation_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_error.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_revocation_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('access link revocation providers', () {
    // REQ-049: canceling a link is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(accessLinkRevocationRepositoryProvider), isA<AccessLinkRevocationRepositoryImpl>());
    });

    // REQ-049: the use case cancels the link through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeAccessLinkRevocationRepository();
      final container = ProviderContainer(
        overrides: [accessLinkRevocationRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(revokeAccessLinkProvider)(
        AccessLink(id: 'l1', clubId: 'club-modelo', memberId: 'm-joao', createdAt: DateTime.utc(2026, 12, 3, 13)),
        DateTime.utc(2026, 12, 3, 13, 5),
      );

      expect(result, const Success<AccessLinkRevokeError?>(null));
      expect(repository.revoked, ['l1']);
    });
  });
}
