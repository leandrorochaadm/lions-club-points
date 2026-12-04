import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';

void main() {
  // REQ-022: each attendance status has its screen text
  test('should label every attendance status in Portuguese', () {
    expect(
      {for (final status in AttendanceStatus.values) status: status.label},
      {
        AttendanceStatus.pending: 'pendente',
        AttendanceStatus.approved: 'aprovada',
        AttendanceStatus.rejected: 'recusada',
        AttendanceStatus.canceled: 'cancelada',
      },
    );
  });
}
