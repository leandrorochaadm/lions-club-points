import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppSegmentedControl;

/// The segment of one part of the Presença tab.
Finder attendanceTabOption(AttendanceTab tab) =>
    find.descendant(of: find.byKey(AttendanceTabKeys.bar), matching: find.textContaining(tab.label));

AttendanceTab selectedAttendanceTab(WidgetTester tester) => tester
    .widget<AppSegmentedControl<AttendanceTab>>(
      find.descendant(
        of: find.byKey(AttendanceTabKeys.bar),
        matching: find.byType(AppSegmentedControl<AttendanceTab>),
      ),
    )
    .selected;
