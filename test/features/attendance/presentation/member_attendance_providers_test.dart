import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import '../../../helpers/member_attendance_fakes.dart';

void main() {
  group('member attendance providers', () {
    // REQ-027: the member's own attendances are read through the repository of the graph
    test('listMyAttendancesProvider should use the overridden repository', () async {
      final repository = FakeMemberAttendanceRepository()
        ..attendances = [
          Attendance(
            id: 'att-1',
            activityId: 'act-1',
            memberId: 'mem-1',
            day: DateTime(2026, 8, 5),
            status: AttendanceStatus.approved,
            activityName: 'Reunião de 5 de agosto',
            points: 10,
          ),
        ];
      final container = ProviderContainer(
        overrides: [memberAttendanceRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final result = await container.read(listMyAttendancesProvider)();

      expect(result.valueOrNull!.items, repository.attendances);
      expect(repository.listCalls, 1);
    });
  });
}
