import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_decision_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_decision_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/approve_membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/reject_membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/membership_decision_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('membership decision providers', () {
    ProviderContainer containerWith(FakeMembershipDecisionRepository repository) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [membershipDecisionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      container.listen(pendingMembershipRequestsProvider, (_, _) {});
      return container;
    }

    // REQ-037: deciding is wired from the Supabase client up to the use cases
    test('should wire the data source, repository and use cases to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(membershipDecisionRemoteDataSourceProvider), isA<MembershipDecisionRemoteDataSource>());
      expect(container.read(membershipDecisionRepositoryProvider), isA<MembershipDecisionRepositoryImpl>());
      expect(container.read(approveMembershipRequestProvider), isA<ApproveMembershipRequest>());
      expect(container.read(rejectMembershipRequestProvider), isA<RejectMembershipRequest>());
    });

    // REQ-037: request of "Carlos Pereira", (69) 99999-0004: the board sees 1 request with name, Club and WhatsApp
    test('should give the pending requests of the repository', () async {
      final request = MembershipRequest(
        id: 'r1',
        clubId: 'club-modelo',
        fullName: 'Carlos Pereira',
        whatsApp: '69999990004',
        status: MembershipRequestStatus.pending,
        createdAt: DateTime.utc(2026, 12, 3, 23),
        clubName: 'Lions Clube Modelo',
      );
      final repository = FakeMembershipDecisionRepository()..pendingResult = Result.success([request]);

      final requests = await containerWith(repository).read(pendingMembershipRequestsProvider.future);

      expect(requests, [request]);
    });

    // REQ-037: when the list cannot be read the provider is in error with the failure
    test('should turn a failure into an AsyncError', () async {
      final repository = FakeMembershipDecisionRepository()..pendingResult = const Result.failure(NetworkFailure());
      final container = containerWith(repository);

      await expectLater(container.read(pendingMembershipRequestsProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(pendingMembershipRequestsProvider), isA<AsyncError<List<MembershipRequest>>>());
      expect(container.read(pendingMembershipRequestsProvider).error, isA<NetworkFailure>());
    });
  });
}
