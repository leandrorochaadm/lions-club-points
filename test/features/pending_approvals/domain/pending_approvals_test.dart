import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';

import '../../../helpers/pending_attendance_fixtures.dart';

void main() {
  group('PendingAttendanceGroup', () {
    PendingAttendanceGroup group({bool otherActivity = false, int count = 2}) => PendingAttendanceGroup(
      activity: otherActivity ? campaign : meeting,
      attendances: pendingAttendancesOf(meeting, count),
    );

    // REQ-034: each group shows its number
    test('should count its attendances', () {
      expect(group(count: 25).count, 25);
      expect(group(count: 8).count, 8);
    });

    // REQ-034: groups with the same activity and attendances are the same group
    test('should compare by value', () {
      expect(group(), group());
      expect(group().hashCode, group().hashCode);
      expect(group(otherActivity: true), isNot(group()));
      expect(group(count: 3), isNot(group()));
    });
  });

  group('PendingApprovals', () {
    final request = requestCreatedAt('r1', DateTime.utc(2026, 12, 1, 12));

    PendingAttendanceGroup meetingGroup() =>
        PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 1));

    // REQ-034: nothing pending means no group and no membership request
    test('should be empty only without groups and requests', () {
      expect(const PendingApprovals().isEmpty, isTrue);
      expect(PendingApprovals(attendanceGroups: [meetingGroup()]).isEmpty, isFalse);
      expect(PendingApprovals(membershipRequests: [request]).isEmpty, isFalse);
    });

    // REQ-034: pending approvals with the same groups and requests are the same
    test('should compare by value', () {
      PendingApprovals full() => PendingApprovals(attendanceGroups: [meetingGroup()], membershipRequests: [request]);

      expect(full(), full());
      expect(full().hashCode, full().hashCode);
      expect(PendingApprovals(attendanceGroups: [meetingGroup()]), isNot(full()));
      expect(PendingApprovals(membershipRequests: [request]), isNot(full()));
    });
  });
}
