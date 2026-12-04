import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/demo/demo_repositories.dart';
import 'package:lions_club_points/demo/demo_store.dart';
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
