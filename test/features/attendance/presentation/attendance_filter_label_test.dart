import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter_label.dart';

void main() {
  // REQ-028: the screen offers the filter Todas, Pendentes, Aprovadas, Recusadas and Canceladas
  test('should label every filter', () {
    expect(
      {for (final filter in AttendanceFilter.values) filter: filter.label},
      {
        AttendanceFilter.all: 'Todas',
        AttendanceFilter.pending: 'Pendentes',
        AttendanceFilter.approved: 'Aprovadas',
        AttendanceFilter.rejected: 'Recusadas',
        AttendanceFilter.canceled: 'Canceladas',
      },
    );
  });
}
