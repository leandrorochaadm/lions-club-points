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

    // REQ-027: on 10/20, the meeting of 08/05, out of the activity list: "Reunião de 5 de agosto", approved, 10 points
    test('should read a row of my_attendances with the activity name and the points', () {
      final entity = model({'status': 'approved', 'activity_name': 'Reunião de 5 de agosto', 'points': 10}).toEntity();

      expect(entity.activityName, 'Reunião de 5 de agosto');
      expect(entity.status, AttendanceStatus.approved);
      expect(entity.points, 10);
      expect(entity.day, DateTime(2026, 8, 5));
    });

    // REQ-027: pending, rejected and canceled attendances also appear in the member's list
    test('should read every status of a row of my_attendances', () {
      for (final status in AttendanceStatus.values) {
        expect(model({'status': status.apiValue, 'activity_name': 'Reunião', 'points': 10}).status, status);
      }
    });

    test('should leave the activity name and the points null on an item of member_activities', () {
      final entity = model().toEntity();

      expect(entity.activityName, isNull);
      expect(entity.points, isNull);
    });

    test('should differ when the activity name or the points change', () {
      const base = <String, dynamic>{'activity_name': 'Reunião de 5 de agosto', 'points': 10};

      expect(model(base), model(base));
      expect(model({...base, 'activity_name': 'Reunião de 12 de agosto'}), isNot(model(base)));
      expect(model({...base, 'points': 20}), isNot(model(base)));
    });

    // REQ-083: the instant the attendance was marked is read from created_at, in UTC
    test('should read created_at as a UTC instant', () {
      final entity = model({'created_at': '2026-08-06T03:30:00+00:00'}).toEntity();

      expect(entity.createdAt, DateTime.utc(2026, 8, 6, 3, 30));
      expect(entity.createdAt!.isUtc, isTrue);
      expect(model({'created_at': '2026-08-06T03:30:00+00:00'}).createdAt, DateTime.utc(2026, 8, 6, 3, 30));
    });

    // REQ-083: created_at is optional: rows of member_activities and my_attendances may not bring it
    test('should leave createdAt null without created_at', () {
      expect(model().createdAt, isNull);
      expect(model().toEntity().createdAt, isNull);
    });

    // REQ-083: models with a different created_at are different
    test('should differ when created_at changes', () {
      const base = <String, dynamic>{'created_at': '2026-08-05T15:00:00+00:00'};

      expect(model(base), model(base));
      expect(model({'created_at': '2026-08-06T15:00:00+00:00'}), isNot(model(base)));
      expect(model(), isNot(model(base)));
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
