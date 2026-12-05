import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';

// REQ-088
extension AttendanceTabLabel on AttendanceTab {
  String get label => switch (this) {
    AttendanceTab.mark => S.attendanceTabMark,
    AttendanceTab.mine => S.attendanceTabMine,
  };
}
