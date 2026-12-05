import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';

void main() {
  group('AttendanceTab', () {
    // REQ-088: the Presença tab has two parts, Marcar and Minhas, in this order
    test('should declare the mark and mine parts in order', () {
      expect(AttendanceTab.values, [AttendanceTab.mark, AttendanceTab.mine]);
    });

    // REQ-088: Marcar is the activities to mark attendance, Minhas is my attendances
    test('should give each part its address', () {
      expect(AttendanceTab.mark.location, Routes.memberActivities);
      expect(AttendanceTab.mine.location, Routes.myAttendances);
      expect(AttendanceTab.mark.location, '/associado/eventos');
      expect(AttendanceTab.mine.location, '/associado/presencas');
    });
  });
}
