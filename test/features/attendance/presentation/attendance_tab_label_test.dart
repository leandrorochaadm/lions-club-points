import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab_label.dart';

void main() {
  // REQ-088: the two parts read "Marcar" and "Minhas"
  test('should label each part of the attendance tab', () {
    expect(AttendanceTab.values.map((tab) => tab.label), ['Marcar', 'Minhas']);
  });
}
