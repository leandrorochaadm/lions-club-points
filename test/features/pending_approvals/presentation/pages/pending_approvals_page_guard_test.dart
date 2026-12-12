import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';

import '../../../../helpers/attendance_approval_fakes.dart';
import '../../../../helpers/membership_decision_fakes.dart';
import '../../../../helpers/pending_attendance_fixtures.dart';
import '../../../../helpers/screen_guard.dart';

ProviderContainer _container() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    membershipDecisionRepositoryProvider.overrideWithValue(
      FakeMembershipDecisionRepository()
        ..pendingResult = Result.success([
          MembershipRequest(
            id: 'r1',
            clubId: 'c1',
            fullName: 'Carlos Pereira',
            whatsApp: '69999990004',
            status: MembershipRequestStatus.pending,
            createdAt: DateTime(2026, 12, 3, 20),
            clubName: 'Lions Clube de Ji-Paraná',
          ),
        ]),
    ),
    attendanceApprovalRepositoryProvider.overrideWithValue(
      FakeAttendanceApprovalRepository()..pendingAttendances = pendingAttendancesOf(meeting, 8),
    ),
    activityPollProvider.overrideWith((ref, _) async => null),
    pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
  ],
);

void main() {
  testWidgets('PendingApprovalsPage survives large text, iOS and reduced motion', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const PendingApprovalsPage(),
      container: _container,
      hasAmbientLoop: true,
    );
  });
}
