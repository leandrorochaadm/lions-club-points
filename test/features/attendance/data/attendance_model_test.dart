import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/data/models/attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

void main() {
  Map<String, dynamic> row() => {
    'id': 'att-1',
    'activity_id': 'act-1',
    'member_id': 'mem-1',
    'day': '2026-08-05',
    'status': 'pending',
  };

  AttendanceModel model([Map<String, dynamic> changes = const {}]) => AttendanceModel.fromJson({...row(), ...changes});

  group('AttendanceModel', () {
    test('should read an item and convert it to the entity', () {
      expect(
        model().toEntity(),
        Attendance(
          id: 'att-1',
          activityId: 'act-1',
          memberId: 'mem-1',
          day: DateTime(2026, 8, 5),
          status: AttendanceStatus.pending,
        ),
      );
    });

    // REQ-022: a marked attendance is read as pending and an approved one as approved
    test('should read the status by its api value', () {
      expect(model().status, AttendanceStatus.pending);
      expect(model({'status': 'approved'}).status, AttendanceStatus.approved);
    });

    test('should throw for an unknown status', () {
      expect(() => model({'status': 'unknown'}), throwsFormatException);
    });

    test('should be equal when every field is equal', () {
      expect(model(), model());
      expect(model().hashCode, model().hashCode);
    });

    test('should differ when any field changes', () {
      const changes = <Map<String, dynamic>>[
        {'id': 'att-2'},
        {'activity_id': 'act-2'},
        {'member_id': 'mem-2'},
        {'day': '2026-08-06'},
        {'status': 'approved'},
      ];

      for (final change in changes) {
        expect(model(change), isNot(model()), reason: '$change');
      }
    });
  });
}
