import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/board_contact_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/board_contact_fakes.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/screen_guard.dart';

final _now = DateTime.utc(2026, 8, 20, 15);

/// A long enough list to scroll with 200% text, with every kind of day.
final _activities = [
  for (var index = 1; index <= 8; index++)
    MemberActivity(
      activity: Activity(
        id: 'a$index',
        clubId: '',
        activityTypeId: '',
        typeName: 'Reunião',
        name: 'Reunião ordinária $index',
        startDate: DateTime(2026, 8, index),
        endDate: DateTime(2026, 8, index),
        points: 10,
      ),
      attendances: [
        if (index.isEven)
          Attendance(
            id: 't$index',
            activityId: 'a$index',
            memberId: 'm1',
            day: DateTime(2026, 8, index),
            status: AttendanceStatus.values[index % AttendanceStatus.values.length],
          ),
      ],
    ),
];

ProviderContainer _container() {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      nowProvider.overrideWithValue(_now),
      memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository()..activities = _activities),
      memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
      boardContactRepositoryProvider.overrideWithValue(FakeBoardContactRepository()),
      memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()),
    ],
  );
  // Starts loading right away, so the two pumps of the reduce motion case deliver all the data.
  container.listen(memberActivitiesProvider, (_, _) {});
  container.listen(myMemberAccessProvider, (_, _) {});
  return container;
}

void main() {
  testWidgets('member activities screen guards', (tester) async {
    await expectScreenGuards(
      tester,
      build: () => const MemberActivitiesPage(),
      container: _container,
      // The dot of an attendance waiting for approval is live.
      hasAmbientLoop: true,
    );
  });
}
