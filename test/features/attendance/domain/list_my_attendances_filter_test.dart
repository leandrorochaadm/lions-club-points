import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/list_my_attendances.dart';

import '../../../helpers/member_attendance_fakes.dart';

Attendance _attendance(int index, AttendanceStatus status) => Attendance(
  id: 'att-$index',
  activityId: 'act-$index',
  memberId: 'mem-joao',
  day: DateTime(2026, 10, 20 - index),
  status: status,
);

void main() {
  group('ListMyAttendances with a status filter', () {
    late FakeMemberAttendanceRepository repository;
    late ListMyAttendances listMyAttendances;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      listMyAttendances = ListMyAttendances(repository);
    });

    // REQ-028: João without a rejected attendance chooses "Recusadas": 0 attendances
    test('should pass the status to the repository', () async {
      repository.attendances = [_attendance(0, AttendanceStatus.approved), _attendance(1, AttendanceStatus.pending)];

      final page = (await listMyAttendances(status: AttendanceStatus.rejected)).valueOrNull!;

      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
      expect(repository.listed, [(limit: 21, offset: 0)]);
      expect(repository.listedStatuses, [AttendanceStatus.rejected]);
    });

    // REQ-028: without a filter every attendance is asked for
    test('should pass null when there is no filter', () async {
      await listMyAttendances();

      expect(repository.listedStatuses, [null]);
    });

    // REQ-028: João with 2 pending attendances chooses "Pendentes": 2 attendances
    test('should return only the 2 pending attendances', () async {
      repository.attendances = [
        _attendance(0, AttendanceStatus.approved),
        _attendance(1, AttendanceStatus.pending),
        _attendance(2, AttendanceStatus.approved),
        _attendance(3, AttendanceStatus.pending),
      ];

      final page = (await listMyAttendances(status: AttendanceStatus.pending)).valueOrNull!;

      expect(page.items, [repository.attendances[1], repository.attendances[3]]);
      expect(page.hasMore, isFalse);
    });

    // REQ-028: the next page stays within the chosen status
    test('should page within the status', () async {
      repository.attendances = [for (var i = 0; i < 25; i++) _attendance(i, AttendanceStatus.approved)];

      final page = (await listMyAttendances(offset: 20, status: AttendanceStatus.approved)).valueOrNull!;

      expect(page.items, hasLength(5));
      expect(page.hasMore, isFalse);
      expect(repository.listed, [(limit: 21, offset: 20)]);
      expect(repository.listedStatuses, [AttendanceStatus.approved]);
    });
  });
}
