import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

/// Filters offered on the screen with the member's attendances, in the order they are shown.
// REQ-028
enum AttendanceFilter {
  all,
  pending,
  approved,
  rejected,
  canceled;

  /// Null means every status.
  AttendanceStatus? get status => switch (this) {
    AttendanceFilter.all => null,
    AttendanceFilter.pending => AttendanceStatus.pending,
    AttendanceFilter.approved => AttendanceStatus.approved,
    AttendanceFilter.rejected => AttendanceStatus.rejected,
    AttendanceFilter.canceled => AttendanceStatus.canceled,
  };
}
