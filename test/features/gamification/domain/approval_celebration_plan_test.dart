import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/gamification/domain/entities/approval_celebration_plan.dart';

import '../../../helpers/seen_approval_fakes.dart';

void main() {
  group('ApprovalCelebrationPlan', () {
    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos"
    test('should celebrate the points of an approved attendance not seen yet', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('a1', points: 10)],
        seenIds: const {},
      );

      expect(plan.pointsToCelebrate, 10);
      expect(plan.seenIdsAfter, {'a1'});
    });

    // REQ-080: two approved attendances, of 10 and 5 points, João opens the app: 1 celebration with "+15 pontos"
    test('should sum several approved attendances not seen yet into one celebration', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('a1', points: 10), celebrationAttendance('a2', points: 5)],
        seenIds: const {},
      );

      expect(plan.pointsToCelebrate, 15);
      expect(plan.seenIdsAfter, {'a1', 'a2'});
    });

    // REQ-080: João closes and opens the app again on the same device: 0 celebrations
    test('should celebrate nothing when every approved attendance was already seen', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('a1', points: 10), celebrationAttendance('a2', points: 5)],
        seenIds: const {'a1', 'a2'},
      );

      expect(plan.pointsToCelebrate, 0);
      expect(plan.seenIdsAfter, {'a1', 'a2'});
    });

    // REQ-080: João opens the app on another device, where he had signed in before: 1 celebration with "+10 pontos"
    test('should celebrate only the approved attendance not seen on this device', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('new', points: 10), celebrationAttendance('old', points: 5)],
        seenIds: const {'old'},
      );

      expect(plan.pointsToCelebrate, 10);
      expect(plan.seenIdsAfter, {'new', 'old'});
    });

    // REQ-080: first opening on the device, with 3 approved attendances: 0 celebrations
    test('should celebrate nothing on the first time on the device and mark every approved attendance as seen', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [
          celebrationAttendance('a1', points: 10),
          celebrationAttendance('a2', points: 5),
          celebrationAttendance('a3', points: 3),
        ],
        seenIds: null,
      );

      expect(plan.pointsToCelebrate, 0);
      expect(plan.seenIdsAfter, {'a1', 'a2', 'a3'});
    });

    // REQ-080: app in the background, the board approves an attendance of 10 points, João comes back: 1 celebration
    // with "+10 pontos"
    test('should celebrate an attendance approved after the last check', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('just-approved', points: 10), celebrationAttendance('a1', points: 5)],
        seenIds: const {'a1'},
      );

      expect(plan.pointsToCelebrate, 10);
      expect(plan.seenIdsAfter, {'just-approved', 'a1'});
    });

    // REQ-080: an attendance the board launched already approved also counts
    test('should celebrate an attendance launched already approved by the board', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('board-launched', points: 10)],
        seenIds: const {},
      );

      expect(plan.pointsToCelebrate, 10);
    });

    // REQ-080: seen ids no longer approved stay marked, so an attendance seen once is never celebrated again
    test('should keep the ids already seen in the ids seen after', () {
      final plan = ApprovalCelebrationPlan.from(
        approved: [celebrationAttendance('a2', points: 5)],
        seenIds: const {'a1'},
      );

      expect(plan.pointsToCelebrate, 5);
      expect(plan.seenIdsAfter, {'a1', 'a2'});
    });

    // REQ-080: no approved attendance: 0 celebrations
    test('should celebrate nothing without approved attendances', () {
      final plan = ApprovalCelebrationPlan.from(approved: const [], seenIds: const {});

      expect(plan.pointsToCelebrate, 0);
      expect(plan.seenIdsAfter, isEmpty);
    });

    test('should compare by value', () {
      const plan = ApprovalCelebrationPlan(pointsToCelebrate: 10, seenIdsAfter: {'a1'});

      expect(plan, const ApprovalCelebrationPlan(pointsToCelebrate: 10, seenIdsAfter: {'a1'}));
      expect(plan.hashCode, const ApprovalCelebrationPlan(pointsToCelebrate: 10, seenIdsAfter: {'a1'}).hashCode);
      expect(plan, isNot(const ApprovalCelebrationPlan(pointsToCelebrate: 5, seenIdsAfter: {'a1'})));
      expect(plan, isNot(const ApprovalCelebrationPlan(pointsToCelebrate: 10, seenIdsAfter: {'a2'})));
    });
  });
}
