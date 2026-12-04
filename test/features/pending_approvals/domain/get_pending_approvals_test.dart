import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/usecases/get_pending_approvals.dart';

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';

void main() {
  group('GetPendingApprovals', () {
    late FakeAttendanceApprovalRepository attendances;
    late FakeMembershipDecisionRepository membershipRequests;
    late GetPendingApprovals getPendingApprovals;

    setUp(() {
      attendances = FakeAttendanceApprovalRepository();
      membershipRequests = FakeMembershipDecisionRepository();
      getPendingApprovals = GetPendingApprovals(attendances, membershipRequests);
    });

    Future<PendingApprovals> read() async => (await getPendingApprovals()).valueOrNull!;

    final firstOfDecember = requestCreatedAt('r-0112', DateTime.utc(2026, 12, 1, 12));
    final thirdOfDecember = requestCreatedAt('r-0312', DateTime.utc(2026, 12, 3, 12));

    // REQ-034: 25 pending of the meeting of 08/05 and 8 of the campaign of 08/09: 1st "Reunião de 5 de agosto (25)",
    // 2nd "Campanha de 9 de agosto (8)"
    test('should group pending attendances by activity, oldest first, with the count when two activities have '
        'pending attendances', () async {
      attendances.pendingAttendances = [...pendingAttendancesOf(meeting, 25), ...pendingAttendancesOf(campaign, 8)];

      final groups = (await read()).attendanceGroups;

      expect(groups.map((group) => (group.activity.name, group.count)), [
        ('Reunião de 5 de agosto', 25),
        ('Campanha de 9 de agosto', 8),
      ]);
      expect(groups.first.attendances, hasLength(25));
      expect(groups.first.attendances.every((item) => item.activity.id == meeting.id), isTrue);
    });

    // REQ-034: the groups go from the oldest activity to the newest, whatever order the attendances come in
    test('should order groups by activity start date when the repository returns them unordered', () async {
      attendances.pendingAttendances = [
        pendingAttendanceOf('c1', activity: campaign),
        pendingAttendanceOf('m1', activity: meeting),
        pendingAttendanceOf('c2', activity: campaign),
      ];

      final groups = (await read()).attendanceGroups;

      expect(groups.map((group) => group.activity.id), [meeting.id, campaign.id]);
      expect(groups.map((group) => group.count), [1, 2]);
    });

    // REQ-034: 2 membership requests, of 12/01 and 12/03, plus the groups above: 2 requests after the groups, the one
    // of 12/01 first
    test('should list membership requests after the groups, oldest first', () async {
      attendances.pendingAttendances = [...pendingAttendancesOf(meeting, 25), ...pendingAttendancesOf(campaign, 8)];
      membershipRequests.pendingResult = Result.success([thirdOfDecember, firstOfDecember]);

      final approvals = await read();

      expect(approvals.membershipRequests, [firstOfDecember, thirdOfDecember]);
      expect(approvals.attendanceGroups.map((group) => group.count), [25, 8]);
    });

    // REQ-034: nothing pending: 0 items, "Nenhuma aprovação pendente."
    test('should return empty pending approvals when nothing is pending', () async {
      final approvals = await read();

      expect(approvals, const PendingApprovals());
      expect(approvals.attendanceGroups, isEmpty);
      expect(approvals.membershipRequests, isEmpty);
      expect(approvals.isEmpty, isTrue);
    });

    // REQ-034: without pending attendances the list has only the membership requests, oldest first
    test('should return only membership requests when no attendance is pending', () async {
      membershipRequests.pendingResult = Result.success([thirdOfDecember, firstOfDecember]);

      final approvals = await read();

      expect(approvals.attendanceGroups, isEmpty);
      expect(approvals.membershipRequests, [firstOfDecember, thirdOfDecember]);
      expect(approvals.isEmpty, isFalse);
    });

    // REQ-034: two activities of the same day are ordered by name, then by id
    test('should break ties by activity name when two activities start on the same day', () async {
      final day = DateTime(2026, 8, 5);
      attendances.pendingAttendances = [
        pendingAttendanceOf('1', activity: activityOn('act-c', 'Reunião', day)),
        pendingAttendanceOf('2', activity: activityOn('act-b', 'Reunião', day)),
        pendingAttendanceOf('3', activity: activityOn('act-z', 'Campanha', day)),
      ];

      final groups = (await read()).attendanceGroups;

      expect(groups.map((group) => group.activity.id), ['act-z', 'act-b', 'act-c']);
    });

    // REQ-034: inside a group the attendances go by day, then by member name ignoring accents, then by id
    test('should order attendances of a group by day and member name', () async {
      final alvaro = memberNamed('alvaro', 'Álvaro');
      final bruno = memberNamed('bruno', 'Bruno');
      final first = DateTime(2026, 8, 5);
      final second = DateTime(2026, 8, 6);
      attendances.pendingAttendances = [
        pendingAttendanceOf('d', activity: meeting, member: alvaro, day: second),
        pendingAttendanceOf('c', activity: meeting, member: bruno, day: first),
        pendingAttendanceOf('b', activity: meeting, member: alvaro, day: first),
        pendingAttendanceOf('a', activity: meeting, member: alvaro, day: first),
      ];

      final group = (await read()).attendanceGroups.single;

      expect(group.attendances.map((item) => item.attendance.id), ['a', 'b', 'c', 'd']);
    });

    // REQ-034: membership requests of the same instant are ordered by id
    test('should break ties by id when two membership requests have the same date', () async {
      final createdAt = DateTime.utc(2026, 12, 1, 12);
      final second = requestCreatedAt('r2', createdAt);
      final first = requestCreatedAt('r1', createdAt);
      membershipRequests.pendingResult = Result.success([second, first]);

      expect((await read()).membershipRequests, [first, second]);
    });

    // REQ-034: only pending attendances are listed
    test('should ignore attendances that are not pending', () async {
      attendances.pendingAttendances = [
        pendingAttendanceOf('p', activity: meeting),
        pendingAttendanceOf('a', activity: meeting, status: AttendanceStatus.approved),
        pendingAttendanceOf('r', activity: campaign, status: AttendanceStatus.rejected),
      ];

      final groups = (await read()).attendanceGroups;

      expect(groups.single.activity.id, meeting.id);
      expect(groups.single.attendances.map((item) => item.attendance.id), ['p']);
    });

    // REQ-054: a canceled activity leaves the pending approvals; when it was the only one, nothing is left
    test('should leave out the group of a canceled activity', () async {
      final canceled = activityOn('act-x', 'Bingo', DateTime(2026, 8, 7), canceledAt: DateTime(2026, 8, 8));
      attendances.pendingAttendances = [pendingAttendanceOf('x', activity: canceled)];

      final approvals = await read();

      expect(approvals.attendanceGroups, isEmpty);
      expect(approvals.isEmpty, isTrue);
    });

    // REQ-054: meeting of 08/12 with 5 pending, 30 pending in total, and the board cancels it: 0 of 08/12, 25 pending
    test('should leave out the canceled 12/08 meeting and keep 25 pending', () async {
      final canceled = activityOn(
        'act-1208',
        'Reunião de 12 de agosto',
        DateTime(2026, 8, 12),
        canceledAt: DateTime(2026, 8, 13),
      );
      attendances.pendingAttendances = [...pendingAttendancesOf(canceled, 5), ...pendingAttendancesOf(meeting, 25)];

      final groups = (await read()).attendanceGroups;

      expect(groups.single.activity.id, meeting.id);
      expect(groups.single.count, 25);
    });

    // REQ-054: the only activity with pending attendances is canceled: the membership requests stay, oldest first
    test('should keep membership requests when the only activity is canceled', () async {
      final canceled = activityOn('act-x', 'Bingo', DateTime(2026, 8, 7), canceledAt: DateTime(2026, 8, 8));
      attendances.pendingAttendances = pendingAttendancesOf(canceled, 5);
      membershipRequests.pendingResult = Result.success([thirdOfDecember, firstOfDecember]);

      final approvals = await read();

      expect(approvals.attendanceGroups, isEmpty);
      expect(approvals.membershipRequests, [firstOfDecember, thirdOfDecember]);
      expect(approvals.isEmpty, isFalse);
    });

    // REQ-034: the list comes all at once: without the attendances there is no list
    test('should fail when reading pending attendances fails', () async {
      attendances.pendingResult = const Result<List<PendingAttendance>>.failure(NetworkFailure());
      membershipRequests.pendingResult = const Result<List<MembershipRequest>>.failure(UnexpectedFailure());

      final result = await getPendingApprovals();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });

    // REQ-034: the list comes all at once: without the membership requests there is no list
    test('should fail when reading membership requests fails', () async {
      attendances.pendingAttendances = pendingAttendancesOf(meeting, 2);
      membershipRequests.pendingResult = const Result<List<MembershipRequest>>.failure(NetworkFailure());

      final result = await getPendingApprovals();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });
  });
}
