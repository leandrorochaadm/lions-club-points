import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/issue_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('access link providers', () {
    // REQ-047: issuing a link is wired from the Supabase client up to the use case
    test('should wire the data source, repository and use case to the graph', () {
      final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
      addTearDown(container.dispose);

      expect(container.read(accessLinkRemoteDataSourceProvider), isA<AccessLinkRemoteDataSource>());
      expect(container.read(accessLinkRepositoryProvider), isA<AccessLinkRepositoryImpl>());
      expect(container.read(issueAccessLinkProvider), isA<IssueAccessLink>());
    });
  });
}
