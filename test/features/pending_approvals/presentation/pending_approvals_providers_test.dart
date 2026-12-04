import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/attendance_approval_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/usecases/get_pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  group('pending approvals providers', () {
    ProviderContainer containerWith(
      FakeAttendanceApprovalRepository attendances,
      FakeMembershipDecisionRepository membershipRequests,
    ) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
          membershipDecisionRepositoryProvider.overrideWithValue(membershipRequests),
        ],
      );
      addTearDown(container.dispose);
      container.listen(pendingApprovalsProvider, (_, _) {});
      return container;
    }

    // REQ-034: the pending approvals are wired from the Supabase client up to the use case
    test('should wire the data source, repository and use case to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(attendanceApprovalRemoteDataSourceProvider), isA<AttendanceApprovalRemoteDataSource>());
      expect(container.read(attendanceApprovalRepositoryProvider), isA<AttendanceApprovalRepositoryImpl>());
      expect(container.read(getPendingApprovalsProvider), isA<GetPendingApprovals>());
    });

    // REQ-034: the board sees the attendance groups and the membership requests in a single list
    test('should expose the groups and the membership requests', () async {
      final request = requestCreatedAt('r1', DateTime.utc(2026, 12, 1, 12));
      final attendances = FakeAttendanceApprovalRepository()
        ..pendingAttendances = [...pendingAttendancesOf(campaign, 8), ...pendingAttendancesOf(meeting, 25)];
      final membershipRequests = FakeMembershipDecisionRepository()..pendingResult = Result.success([request]);

      final approvals = await containerWith(attendances, membershipRequests).read(pendingApprovalsProvider.future);

      expect(approvals.attendanceGroups.map((group) => group.count), [25, 8]);
      expect(approvals.membershipRequests, [request]);
    });

    // REQ-034: a failed reading is an error, never an empty list
    test('should expose the failure as an error', () async {
      final attendances = FakeAttendanceApprovalRepository()
        ..pendingResult = const Result<List<PendingAttendance>>.failure(NetworkFailure());
      final container = containerWith(attendances, FakeMembershipDecisionRepository());

      await expectLater(container.read(pendingApprovalsProvider.future), throwsA(isA<NetworkFailure>()));

      expect(container.read(pendingApprovalsProvider), isA<AsyncError<Object?>>());
    });
  });
}
