import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';

import '../../../../helpers/attendance_tab_finders.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  // REQ-027: João opens his attendances from the activities screen
  testWidgets('should open my attendances from the activities', (tester) async {
    await pumpAppWithRouter(
      tester,
      const MemberActivitiesPage(),
      container: ProviderContainer(
        retry: (_, _) => null,
        overrides: [memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository())],
      ),
      destinations: [Routes.myAttendances],
    );
    await tester.pumpAndSettle();

    await tester.tap(attendanceTabOption(AttendanceTab.mine));
    await tester.pumpAndSettle();

    expect(find.text('destino: /associado/presencas'), findsOneWidget);
  });
}
