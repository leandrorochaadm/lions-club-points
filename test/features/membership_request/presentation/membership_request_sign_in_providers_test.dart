import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_request_sign_in_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/membership_request_sign_in_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('membership request sign in providers', () {
    // REQ-002: the check is wired from the Supabase client up to the repository
    test('should wire the sign in repository to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(membershipRequestSignInRepositoryProvider), isA<MembershipRequestSignInRepositoryImpl>());
    });

    // REQ-002: the use case asks the repository of the graph
    test('should build the use case with the overridden repository', () async {
      final repository = FakeMembershipRequestSignInRepository()
        ..result = const Result.success(MembershipRequestStatus.pending);
      final container = ProviderContainer(
        overrides: [membershipRequestSignInRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(checkMembershipRequestOnSignInProvider)(
        whatsApp: '69999990001',
        password: 'abcdefgh',
      );

      expect(result, const Success<MembershipRequestSignInNotice?>(MembershipRequestSignInNotice.pending));
      expect(repository.calls, hasLength(1));
    });
  });
}
