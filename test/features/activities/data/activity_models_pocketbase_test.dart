import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

RecordModel _record(String collection, Map<String, dynamic> data) => RecordModel.fromJson({
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  ...data,
});

Map<String, dynamic> _activity({Map<String, dynamic> extra = const {}, Map<String, dynamic>? expand}) => {
  'club': 'c1',
  'activity_type': 't1',
  'name': 'Reunião',
  'date': '2026-08-05 00:00:00.000Z',
  'lions_year': 2026,
  'points': 10,
  'note': '',
  'global_cause': '',
  'canceled_at': '',
  'expand':
      expand ??
      {
        'activity_type': {'name': 'Ordinária'},
      },
  ...extra,
};

void main() {
  test('activity reads type name, attendance count and day', () {
    final entity = ActivityModel.fromRecord(
      _record(
        'activity',
        _activity(
          expand: {
            'activity_type': {'name': 'Ordinária'},
            'attendance_via_activity': [
              {'id': 'x1'},
              {'id': 'x2'},
              {'id': 'x3'},
            ],
          },
        ),
      ),
    ).toEntity();

    expect(entity.typeName, 'Ordinária');
    expect(entity.attendanceCount, 3);
    expect(entity.date, DateTime(2026, 8, 5));
    expect(entity.lionsYear.label, '2026-2027');
  });

  test('empty fields become null and missing expand counts zero', () {
    final entity = ActivityModel.fromRecord(_record('activity', _activity())).toEntity();

    expect(entity.note, isNull);
    expect(entity.globalCauseId, isNull);
    expect(entity.globalCauseName, isNull);
    expect(entity.canceledAt, isNull);
    expect(entity.attendanceCount, 0);
  });

  test('global cause and cancellation are read', () {
    final entity = ActivityModel.fromRecord(
      _record(
        'activity',
        _activity(
          extra: {'global_cause': 'causa5', 'canceled_at': '2026-08-20 12:00:00.000Z'},
          expand: {
            'activity_type': {'name': 'Ordinária'},
            'global_cause': {'name': 'Juventude'},
          },
        ),
      ),
    ).toEntity();

    expect(entity.hasGlobalCause, isTrue);
    expect(entity.globalCauseName, 'Juventude');
    expect(entity.isCanceled, isTrue);
  });

  test('activity type reads empty description and archived_at', () {
    final base = {'club': 'c1', 'name': 'Ordinária', 'default_points': 10, 'description': '', 'archived_at': ''};
    final offered = ActivityTypeModel.fromRecord(_record('activity_type', base)).toEntity();
    expect(offered.description, isNull);
    expect(offered.isOffered, isTrue);

    final archived = ActivityTypeModel.fromRecord(
      _record('activity_type', {...base, 'archived_at': '2026-09-01 10:00:00.000Z'}),
    ).toEntity();
    expect(archived.isOffered, isFalse);
  });

  test('global cause with empty archived_at is offered', () {
    final cause = GlobalCauseModel.fromRecord(_record('global_cause', {'name': 'Visão', 'archived_at': ''})).toEntity();
    expect(cause.isOffered, isTrue);
  });

  test('writeBody derives the Lions year from the date and always sends optional keys', () {
    final body = ActivityModel.writeBody(
      activityTypeId: 't1',
      name: 'Reunião',
      date: DateTime(2026, 6, 30),
      points: 10,
    );
    expect(body['lions_year'], 2025);
    expect(body['date'], '2026-06-30 00:00:00.000Z');
    expect(body, containsPair('note', ''));
    expect(body, containsPair('global_cause', ''));

    final july = ActivityModel.writeBody(activityTypeId: 't1', name: 'x', date: DateTime(2026, 7, 1), points: 1);
    expect(july['lions_year'], 2026);
  });

  test('type bodies send description as empty when null', () {
    expect(ActivityTypeModel.updateBody(name: 'x', defaultPoints: 5), {
      'name': 'x',
      'description': '',
      'default_points': 5,
    });
    expect(ActivityTypeModel.createBody(clubId: 'c1', name: 'x', defaultPoints: 5, description: 'd'), {
      'club': 'c1',
      'name': 'x',
      'description': 'd',
      'default_points': 5,
    });
  });

  test('attendance model maps to the entity', () {
    final model = AttendanceModel.fromRecord(_record('attendance', {'activity': 'a1', 'member': 'm1'}));
    expect(model.toEntity(), const Attendance(activityId: 'a1', memberId: 'm1'));
  });
}
