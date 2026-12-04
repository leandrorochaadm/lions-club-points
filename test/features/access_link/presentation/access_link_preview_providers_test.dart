import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_preview_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_preview_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('access link preview providers', () {
    // REQ-017: checking a link is wired from the Supabase client up to the repository
    test('should wire the repository to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(accessLinkPreviewRepositoryProvider), isA<AccessLinkPreviewRepositoryImpl>());
    });

    // REQ-017: the use case checks the link through the repository of the graph
    test('should use the overridden repository in the use case', () async {
      final repository = FakeAccessLinkPreviewRepository()..result = const Result.success(AccessLinkStatus.used);
      final container = ProviderContainer(
        overrides: [accessLinkPreviewRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(previewAccessLinkProvider)('tok');

      expect(result, const Result<bool>.success(false));
      expect(repository.calls, ['tok']);
    });
  });
}
