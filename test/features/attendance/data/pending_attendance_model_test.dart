import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/data/models/pending_attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

Map<String, dynamic> _row({
  String id = 'att-1',
  String activityId = 'act-1',
  String memberId = 'mem-1',
  String day = '2026-08-05',
  String status = 'pending',
  String createdAt = '2026-08-05T15:00:00+00:00',
  String firstName = 'João',
  String activityName = 'Reunião de 5 de agosto',
}) => {
  'id': id,
  'activity_id': activityId,
  'member_id': memberId,
  'day': day,
  'status': status,
  'created_at': createdAt,
  'member': <String, dynamic>{
    'id': memberId,
    'club_id': 'club-a',
    'first_name': firstName,
    'last_name': 'Silva',
    'active': true,
  },
  'activity': <String, dynamic>{
    'id': activityId,
    'club_id': 'club-a',
    'activity_type_id': 'type-1',
    'name': activityName,
    'date': '2026-08-05',
    'end_date': null,
    'points': 10,
    'canceled_at': null,
    'activity_type': <String, dynamic>{'name': 'Reunião'},
  },
};

void main() {
  group('PendingAttendanceModel', () {
    // REQ-034: a pending attendance of João in the "Reunião de 5 de agosto" brings the member and the activity
    test('should build the pending attendance from a row with member and activity', () {
      final pending = PendingAttendanceModel.fromJson(_row()).toEntity();

      expect(pending.attendance.id, 'att-1');
      expect(pending.attendance.activityId, 'act-1');
      expect(pending.attendance.memberId, 'mem-1');
      expect(pending.attendance.day, DateTime(2026, 8, 5));
      expect(pending.attendance.status, AttendanceStatus.pending);
      expect(pending.attendance.createdAt, DateTime.utc(2026, 8, 5, 15));
      expect(pending.member.fullName, 'João Silva');
      expect(pending.activity.name, 'Reunião de 5 de agosto');
      expect(pending.activity.startDate, DateTime(2026, 8, 5));
      expect(pending.activity.endDate, DateTime(2026, 8, 5));
      expect(pending.activity.typeName, 'Reunião');
    });

    // REQ-083: attendance marked at 23h30 of 08/05 in Ji-Paraná: created_at is the UTC instant 03h30 of 08/06
    test('should read created_at as the UTC instant the attendance was marked', () {
      final pending = PendingAttendanceModel.fromJson(_row(createdAt: '2026-08-06T03:30:00+00:00')).toEntity();

      expect(pending.attendance.createdAt, DateTime.utc(2026, 8, 6, 3, 30));
      expect(pending.attendance.createdAt!.isUtc, isTrue);
      expect(PendingAttendanceModel.fromJson(_row()).createdAt, DateTime.utc(2026, 8, 5, 15));
    });

    // REQ-034: an unknown status is never listed as a raw string
    test('should throw when the status is unknown', () {
      expect(() => PendingAttendanceModel.fromJson(_row(status: 'unknown')), throwsFormatException);
    });

    // REQ-034: rows with the same values are the same model
    test('should compare by value', () {
      final base = PendingAttendanceModel.fromJson(_row());

      expect(PendingAttendanceModel.fromJson(_row()), base);
      expect(PendingAttendanceModel.fromJson(_row()).hashCode, base.hashCode);
      for (final other in [
        _row(id: 'att-2'),
        _row(activityId: 'act-2'),
        _row(memberId: 'mem-2'),
        _row(day: '2026-08-06'),
        _row(status: 'approved'),
        _row(createdAt: '2026-08-06T15:00:00+00:00'),
        _row(firstName: 'Pedro'),
        _row(activityName: 'Campanha de 9 de agosto'),
      ]) {
        expect(PendingAttendanceModel.fromJson(other), isNot(base));
      }
    });
  });
}
