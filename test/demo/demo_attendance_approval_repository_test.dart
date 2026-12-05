import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';

void main() {
  late DemoStore store;

  setUp(() => store = DemoStore.seed(DateTime(2026, 12, 4)));

  group('DemoAttendanceApprovalRepository', () {
    // REQ-034: the demo has 3 pending attendances of 2 activities and 2 members
    test('should return the 3 seeded pending attendances', () async {
      final pending = (await DemoAttendanceApprovalRepository(store).pending()).valueOrNull!;

      expect(pending, hasLength(3));
      expect(pending.every((item) => item.attendance.status == AttendanceStatus.pending), isTrue);
      expect(pending.map((item) => item.activity.id).toSet(), hasLength(2));
      expect(pending.map((item) => item.member.id).toSet(), hasLength(2));
      expect(pending.map((item) => item.attendance.id).toSet(), hasLength(3));
      for (final item in pending) {
        expect(item.attendance.activityId, item.activity.id);
        expect(item.attendance.memberId, item.member.id);
        expect(item.attendance.day, item.activity.startDate);
        expect(store.activities.map((activity) => activity.id), contains(item.activity.id));
        expect(store.members, contains(item.member));
      }
    });

    // REQ-034: reading the list does not let the caller change the stored attendances
    test('should return a copy of the stored attendances', () async {
      final pending = (await DemoAttendanceApprovalRepository(store).pending()).valueOrNull!;

      pending.clear();

      expect(store.pendingAttendances, hasLength(3));
    });

    // REQ-035: the board approves one attendance: it leaves the pending list and the member attends the activity
    test('should move an approved attendance out of the pending list', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final first = (await repository.pending()).valueOrNull!.first;

      final result = await repository.approve(first.attendance.id);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      final pending = (await repository.pending()).valueOrNull!;
      expect(pending, hasLength(2));
      expect(pending.map((item) => item.attendance.id), isNot(contains(first.attendance.id)));
      expect(store.attendance[first.activity.id], contains(first.member.id));
    });

    // REQ-035: an attendance that is no longer pending cannot be approved again
    test('should answer notPending for an attendance that is not pending', () async {
      final repository = DemoAttendanceApprovalRepository(store);

      final result = await repository.approve('missing');

      expect(result.valueOrNull, AttendanceApprovalError.notPending);
      expect(store.pendingAttendances, hasLength(3));
    });

    // REQ-035: "Aprovar todas" approves every pending attendance of that activity only
    test('should approve all pending attendances of the activity', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final before = (await repository.pending()).valueOrNull!;
      final activityId = before
          .map((item) => item.activity.id)
          .firstWhere((id) => before.where((item) => item.activity.id == id).length == 2);
      final approved = before.where((item) => item.activity.id == activityId).toList();

      final result = await repository.approveAllOf(activityId);

      expect(result.isSuccess, isTrue);
      final pending = (await repository.pending()).valueOrNull!;
      expect(pending, hasLength(1));
      expect(pending.single.activity.id, isNot(activityId));
      expect(store.attendance[activityId], containsAll(approved.map((item) => item.member.id)));
    });

    // REQ-044: the attendance list of an activity shows the attendances marked as "pendente" in it
    test('should list the pending attendances of an activity', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final all = (await repository.pending()).valueOrNull!;
      final activityId = all
          .map((item) => item.activity.id)
          .firstWhere((id) => all.where((item) => item.activity.id == id).length == 2);

      final result = await repository.ofActivity(activityId);

      expect(
        result.valueOrNull,
        all.where((item) => item.activity.id == activityId).map((item) => item.attendance).toList(),
      );
      expect(result.valueOrNull!.every((item) => item.status == AttendanceStatus.pending), isTrue);
    });
  });

  group('DemoAttendanceApprovalRepository canceled activity', () {
    // REQ-054: the board cancels an activity with 2 pending attendances: they leave the pending approvals
    test('should leave out pending attendances of a canceled activity', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final before = (await repository.pending()).valueOrNull!;
      final activityId = before
          .map((item) => item.activity.id)
          .firstWhere((id) => before.where((item) => item.activity.id == id).length == 2);

      final canceled = await DemoActivityRepository(store).cancel(activityId);

      expect(canceled.isSuccess, isTrue);
      final pending = (await repository.pending()).valueOrNull!;
      expect(pending, hasLength(1));
      expect(pending.single.activity.id, isNot(activityId));
      expect(store.pendingAttendances, hasLength(3));
    });
  });

  group('DemoAttendanceApprovalRepository rejection', () {
    // REQ-036: the board rejects one attendance: it leaves the pending list and counts nothing in the ranking
    test('should remove a rejected attendance without counting it', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final first = (await repository.pending()).valueOrNull!.first;
      final attendedBefore = store.attendance[first.activity.id]?.contains(first.member.id) ?? false;
      expect(attendedBefore, isFalse);

      final result = await repository.reject(first.attendance.id);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      final pending = (await repository.pending()).valueOrNull!;
      expect(pending, hasLength(2));
      expect(pending.map((item) => item.attendance.id), isNot(contains(first.attendance.id)));
      expect(store.attendance[first.activity.id]?.contains(first.member.id) ?? false, isFalse);
    });

    // REQ-036: an attendance that is not pending cannot be rejected
    test('should answer notPending when rejecting an unknown attendance', () async {
      final repository = DemoAttendanceApprovalRepository(store);

      final result = await repository.reject('missing');

      expect(result.valueOrNull, AttendanceApprovalError.notPending);
      expect(store.pendingAttendances, hasLength(3));
    });
  });

  group('DemoAttendanceApprovalRepository rejection fix', () {
    // REQ-046: João appears in the photo and the board changes from "recusada" to "aprovada": 1 approved attendance
    test('should approve a rejected attendance', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final first = (await repository.pending()).valueOrNull!.first;
      await repository.reject(first.attendance.id);

      final listed = (await repository.ofActivity(first.activity.id)).valueOrNull!;
      expect(listed.singleWhere((item) => item.id == first.attendance.id).status, AttendanceStatus.rejected);
      expect(store.rejectedAttendances.map((item) => item.attendance.id), [first.attendance.id]);

      final result = await repository.approve(first.attendance.id);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(store.rejectedAttendances, isEmpty);
      final after = (await repository.ofActivity(first.activity.id)).valueOrNull!;
      expect(after.map((item) => item.id), isNot(contains(first.attendance.id)));
      expect(store.attendance[first.activity.id], contains(first.member.id));
      expect((await repository.approve(first.attendance.id)).valueOrNull, AttendanceApprovalError.notPending);
    });

    // REQ-046: only the board changing it one by one fixes a rejection: "Aprovar todas" and the pending approvals
    // leave the rejected attendance out
    test('should keep a rejected attendance out of the pending list and of approve all', () async {
      final repository = DemoAttendanceApprovalRepository(store);
      final first = (await repository.pending()).valueOrNull!.first;
      await repository.reject(first.attendance.id);

      await repository.approveAllOf(first.activity.id);

      expect(
        (await repository.pending()).valueOrNull!.map((item) => item.attendance.id),
        isNot(contains(first.attendance.id)),
      );
      final listed = (await repository.ofActivity(first.activity.id)).valueOrNull!;
      expect(listed.single.id, first.attendance.id);
      expect(listed.single.status, AttendanceStatus.rejected);
      expect(store.attendance[first.activity.id]?.contains(first.member.id) ?? false, isFalse);
    });
  });

  group('DemoMembershipDecisionRepository', () {
    const repository = DemoMembershipDecisionRepository();

    // REQ-034: the demo has no pending membership request
    test('should return no pending request', () async {
      expect((await repository.pending()).valueOrNull, isEmpty);
    });

    // REQ-034: deciding in the demo succeeds without calling any server
    test('should accept every decision', () async {
      expect((await repository.approve('r1')).valueOrNull, MembershipDecisionOutcome.decided);
      expect((await repository.reject('r1')).valueOrNull, MembershipDecisionOutcome.decided);
    });
  });
}
