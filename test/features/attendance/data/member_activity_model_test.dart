import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/data/models/member_activity_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

void main() {
  Map<String, dynamic> row() => {
    'id': 'act-1',
    'name': 'Reunião de 5 de agosto',
    'type_name': 'Reunião',
    'date': '2026-08-05',
    'end_date': null,
    'points': 10,
    'canceled_at': null,
  };

  MemberActivityModel model([Map<String, dynamic> changes = const {}]) =>
      MemberActivityModel.fromJson({...row(), ...changes});

  group('MemberActivityModel', () {
    // REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
    test('should read a row of the function and convert it to the entity', () {
      final activity = model().toEntity().activity;

      expect(activity.id, 'act-1');
      expect(activity.name, 'Reunião de 5 de agosto');
      expect(activity.typeName, 'Reunião');
      expect(activity.startDate, DateTime(2026, 8, 5));
      expect(activity.points, 10);
      expect(activity.clubId, '');
      expect(activity.activityTypeId, '');
    });

    // REQ-018: a single day activity starts and ends on the same date
    test('should use the start date as end date when end_date is null', () {
      final withoutKey = row()..remove('end_date');

      for (final json in [row(), withoutKey]) {
        final activity = MemberActivityModel.fromJson(json).toEntity().activity;

        expect(activity.endDate, DateTime(2026, 8, 5));
        expect(activity.days, hasLength(1));
      }
    });

    // REQ-018: an activity of several days keeps its start and end dates in the member's list
    test('should map start and end dates when the activity lasts several days', () {
      final activity = model({'date': '2026-12-20', 'end_date': '2026-12-22'}).toEntity().activity;

      expect(activity.startDate, DateTime(2026, 12, 20));
      expect(activity.endDate, DateTime(2026, 12, 22));
      expect(activity.days, hasLength(3));
    });

    // REQ-018: a canceled activity stays in the member's list, marked as canceled
    test('should map canceled_at to a canceled activity', () {
      expect(model({'canceled_at': '2026-08-01T12:00:00Z'}).toEntity().activity.isCanceled, isTrue);
      expect(model().toEntity().activity.isCanceled, isFalse);
    });

    // REQ-022: João marks the meeting of 08/05: 1 pending attendance in the activity of his list
    test('should map the attendances of the member', () {
      final activity = model({
        'attendances': [
          {'id': 'att-1', 'activity_id': 'act-1', 'member_id': 'mem-1', 'day': '2026-08-05', 'status': 'pending'},
        ],
      }).toEntity();

      expect(activity.attendances, [
        Attendance(
          id: 'att-1',
          activityId: 'act-1',
          memberId: 'mem-1',
          day: DateTime(2026, 8, 5),
          status: AttendanceStatus.pending,
        ),
      ]);
    });

    test('should default to no attendances when the key is missing', () {
      expect(model().toEntity().attendances, isEmpty);
    });

    test('should be equal when every field is equal', () {
      expect(model(), model());
      expect(model().hashCode, model().hashCode);
    });

    test('should differ when any field changes', () {
      const changes = <Map<String, dynamic>>[
        {'id': 'act-2'},
        {'name': 'Outra reunião'},
        {'type_name': 'Campanha'},
        {'date': '2026-08-06'},
        {'end_date': '2026-08-07'},
        {'points': 20},
        {'canceled_at': '2026-08-01T12:00:00Z'},
        {
          'attendances': [
            {'id': 'att-1', 'activity_id': 'act-1', 'member_id': 'mem-1', 'day': '2026-08-05', 'status': 'pending'},
          ],
        },
      ];

      for (final change in changes) {
        expect(model(change), isNot(model()), reason: '$change');
      }
    });
  });
}
