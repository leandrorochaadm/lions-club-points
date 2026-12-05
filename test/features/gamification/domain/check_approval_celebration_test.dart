import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/check_approval_celebration.dart';

import '../../../helpers/member_attendance_fakes.dart';
import '../../../helpers/seen_approval_fakes.dart';

void main() {
  group('CheckApprovalCelebration', () {
    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos"
    test('should return the points of the approved attendance not seen and save it as seen', () async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [celebrationAttendance('a1', points: 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 10);
      expect(seen.seenOf('joao'), {'a1'});
      expect(attendances.listedStatuses, everyElement(AttendanceStatus.approved));
    });

    // REQ-080: two approved attendances, of 10 and 5 points, João opens the app: 1 celebration with "+15 pontos"
    test('should sum the approved attendances not seen into one celebration', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [celebrationAttendance('a1', points: 10), celebrationAttendance('a2', points: 5)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 15);
      expect(seen.seenOf('joao'), {'a1', 'a2'});
    });

    // REQ-080: João closes and opens the app again on the same device: 0 celebrations
    test('should return 0 on the second check on the same device', () async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [celebrationAttendance('a1', points: 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});
      final check = CheckApprovalCelebration(attendances, seen);

      expect((await check('joao')).valueOrNull, 10);
      final again = await check('joao');

      expect(again.valueOrNull, 0);
    });

    // REQ-080: João opens the app on another device, where he had signed in before: 1 celebration with "+10 pontos"
    test('should celebrate on another device where the member had signed in before', () async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [celebrationAttendance('a1', points: 10)];
      final firstDevice = FakeSeenApprovalRepository(seen: {'joao': {}});
      final otherDevice = FakeSeenApprovalRepository(seen: {'joao': {}});

      expect((await CheckApprovalCelebration(attendances, firstDevice)('joao')).valueOrNull, 10);
      final result = await CheckApprovalCelebration(attendances, otherDevice)('joao');

      expect(result.valueOrNull, 10);
    });

    // REQ-080: first opening on the device, with 3 approved attendances: 0 celebrations
    test('should return 0 on the first time on the device and save every approved attendance as seen', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [
          celebrationAttendance('a1', points: 10),
          celebrationAttendance('a2', points: 5),
          celebrationAttendance('a3', points: 3),
        ];
      final seen = FakeSeenApprovalRepository();

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 0);
      expect(seen.seenOf('joao'), {'a1', 'a2', 'a3'});
    });

    // REQ-080: Maria signs in for the first time on João's device, with 3 approved attendances: 0 celebrations
    test('should return 0 for Maria the first time on João\'s device', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [
          celebrationAttendance('m1', points: 10, memberId: 'maria'),
          celebrationAttendance('m2', points: 5, memberId: 'maria'),
          celebrationAttendance('m3', points: 3, memberId: 'maria'),
        ];
      final seen = FakeSeenApprovalRepository(
        seen: {
          'joao': {'a1'},
        },
      );

      final result = await CheckApprovalCelebration(attendances, seen)('maria');

      expect(result.valueOrNull, 0);
      expect(seen.seenOf('maria'), {'m1', 'm2', 'm3'});
      expect(seen.seenOf('joao'), {'a1'});
    });

    // REQ-080: app in the background, the board approves an attendance of 10 points, João comes back: 1 celebration
    // with "+10 pontos"
    test('should celebrate an attendance approved while the app was in the background', () async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [celebrationAttendance('a1', points: 5)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});
      final check = CheckApprovalCelebration(attendances, seen);
      await check('joao');

      attendances.attendances = [celebrationAttendance('a2', points: 10), ...attendances.attendances];
      final result = await check('joao');

      expect(result.valueOrNull, 10);
      expect(seen.seenOf('joao'), {'a1', 'a2'});
    });

    // REQ-080: João signs out and Maria signs in on the same device, with João's attendance of 10 points approved and
    // not seen: 0 celebrations with "+10 pontos"
    test('should not celebrate João\'s attendance not seen for Maria', () async {
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});
      // The server only lists the attendances of the signed-in member, so Maria never receives João's.
      final mariaAttendances = FakeMemberAttendanceRepository()
        ..attendances = [celebrationAttendance('m1', points: 3, memberId: 'maria')];

      final result = await CheckApprovalCelebration(mariaAttendances, seen)('maria');

      expect(result.valueOrNull, 0);
      expect(seen.seenOf('maria'), {'m1'});
      expect(seen.seenOf('joao'), isEmpty);
    });

    // REQ-080: rejected attendance: 0 celebrations
    test('should not celebrate a rejected attendance', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [celebrationAttendance('r1', points: 10, status: AttendanceStatus.rejected)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 0);
    });

    // REQ-080: a canceled or pending attendance is not celebrated
    test('should not celebrate a canceled or pending attendance', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [
          celebrationAttendance('c1', points: 10, status: AttendanceStatus.canceled),
          celebrationAttendance('p1', points: 5, status: AttendanceStatus.pending),
          celebrationAttendance('a1', points: 3),
        ];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 3);
      expect(seen.seenOf('joao'), {'a1'});
    });

    // REQ-080: an attendance the board launched already approved also counts
    test('should celebrate an attendance launched already approved by the board', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [celebrationAttendance('board-launched', points: 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 10);
    });

    // REQ-080: every approved attendance is read, page after page, so none is left out of the sum
    test('should read every page of approved attendances', () async {
      final attendances = FakeMemberAttendanceRepository()
        ..attendances = [for (var i = 0; i < 1500; i++) celebrationAttendance('a$i', points: 1)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.valueOrNull, 1500);
      expect(seen.seenOf('joao'), hasLength(1500));
      expect(attendances.listCalls, greaterThan(1));
      expect(attendances.listedStatuses, everyElement(AttendanceStatus.approved));
    });

    // REQ-080: when the attendances cannot be read the failure is passed on and nothing is saved as seen
    test('should pass the failure on without saving anything as seen', () async {
      final attendances = FakeMemberAttendanceRepository()..listResult = const Result.failure(NetworkFailure());
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      final result = await CheckApprovalCelebration(attendances, seen)('joao');

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(seen.saved, isEmpty);
    });
  });
}
