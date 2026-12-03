import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_request_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('membership request providers', () {
    // REQ-010: sending the request is wired from the Supabase client up to the use case
    test('should wire the data source, repository and use case to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(membershipRequestRemoteDataSourceProvider), isA<MembershipRequestRemoteDataSource>());
      expect(container.read(membershipRequestRepositoryProvider), isA<MembershipRequestRepositoryImpl>());
      expect(container.read(submitMembershipRequestProvider), isA<SubmitMembershipRequest>());
    });
  });
}
