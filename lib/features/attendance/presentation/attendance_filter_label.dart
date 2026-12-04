import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';

// REQ-028
extension AttendanceFilterLabel on AttendanceFilter {
  String get label => switch (this) {
    AttendanceFilter.all => S.filterAll,
    AttendanceFilter.pending => S.filterPending,
    AttendanceFilter.approved => S.filterApproved,
    AttendanceFilter.rejected => S.filterRejected,
    AttendanceFilter.canceled => S.filterCanceled,
  };
}
