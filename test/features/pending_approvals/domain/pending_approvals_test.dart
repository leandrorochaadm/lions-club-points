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

    final twoRequests = [request, requestCreatedAt('r2', DateTime.utc(2026, 12, 1, 13))];

    // REQ-038: 25 pending attendances and 2 membership requests: "25 presenças e 2 cadastros para aprovar"
    test('should count 25 attendances and 2 requests when there are 25 pending attendances and 2 requests', () {
      final pending = PendingApprovals(
        attendanceGroups: [
          PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 20)),
          PendingAttendanceGroup(activity: campaign, attendances: pendingAttendancesOf(campaign, 5)),
        ],
        membershipRequests: twoRequests,
      );

      expect(pending.attendanceCount, 25);
      expect(pending.membershipRequestCount, 2);
      expect(pending.totalCount, 27);
    });

    // REQ-038: 5 pending attendances and 0 requests: "5 presenças para aprovar"
    test('should count 5 attendances and 0 requests when there are no requests', () {
      final pending = PendingApprovals(
        attendanceGroups: [PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, 5))],
      );

      expect(pending.attendanceCount, 5);
      expect(pending.membershipRequestCount, 0);
      expect(pending.totalCount, 5);
    });

    // REQ-038: nothing pending: every count is zero
    test('should count zero when nothing is pending', () {
      const pending = PendingApprovals();

      expect(pending.attendanceCount, 0);
      expect(pending.membershipRequestCount, 0);
      expect(pending.totalCount, 0);
    });
  });
}
