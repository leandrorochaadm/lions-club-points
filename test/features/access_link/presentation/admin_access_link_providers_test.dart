import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/repositories/admin_access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/admin_access_link_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('admin access link providers', () {
    // REQ-072: the link the platform admin generates is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(adminAccessLinkRepositoryProvider), isA<AdminAccessLinkRepositoryImpl>());
    });

    // REQ-072: the use case issues the link through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeAdminAccessLinkRepository();
      final container = ProviderContainer(
        overrides: [adminAccessLinkRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(adminIssueAccessLinkProvider)(clubId: 'c1', memberId: 'm-sec');

      expect(result, Result<IssuedAccessLink>.success(secretaryIssuedLink()));
      expect(repository.issued, [(clubId: 'c1', memberId: 'm-sec')]);
    });
  });
}
