import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';

void main() {
  // REQ-028: the screen offers the filters all, pending, approved, rejected and canceled, in this order
  test('should map every filter to its status', () {
    expect(AttendanceFilter.values, [
      AttendanceFilter.all,
      AttendanceFilter.pending,
      AttendanceFilter.approved,
      AttendanceFilter.rejected,
      AttendanceFilter.canceled,
    ]);
    expect(
      {for (final filter in AttendanceFilter.values) filter: filter.status},
      {
        AttendanceFilter.all: null,
        AttendanceFilter.pending: AttendanceStatus.pending,
        AttendanceFilter.approved: AttendanceStatus.approved,
        AttendanceFilter.rejected: AttendanceStatus.rejected,
        AttendanceFilter.canceled: AttendanceStatus.canceled,
      },
    );
  });
}
