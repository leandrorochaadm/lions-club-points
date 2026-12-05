import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  // REQ-088: my attendances are the Minhas part: bar above the filters with Minhas chosen
  testWidgets('should show the tab bar above the filters with Minhas selected', (tester) async {
    await pumpApp(
      tester,
      const MyAttendancesPage(),
      container: ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
          memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(AttendanceTabKeys.option(AttendanceTab.mine)),
        matching: find.byKey(AttendanceTabKeys.selected),
      ),
      findsOneWidget,
    );
    expect(
      tester.getBottomLeft(find.byKey(AttendanceTabKeys.bar)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byKey(MyAttendancesKeys.filterBar)).dy),
    );
  });
}
