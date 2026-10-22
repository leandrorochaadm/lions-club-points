import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activities/data/datasources/pocketbase_activity_remote_data_source.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

import '../../../helpers/fake_pocketbase.dart';

const _instant = r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3}Z$';

Map<String, dynamic> _base(String collection, String id) => {
  'id': id,
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
};

Map<String, dynamic> _type(String id) => {
  ..._base('activity_type', id),
  'club': 'c1',
  'name': 'Ordinária',
  'description': '',
  'default_points': 10,
  'archived_at': '',
};

Map<String, dynamic> _activity(String id) => {
  ..._base('activity', id),
  'club': 'c1',
  'activity_type': 't1',
  'name': 'Reunião',
  'date': '2026-08-05 00:00:00.000Z',
  'lions_year': 2026,
  'points': 10,
  'note': '',
  'global_cause': 'g1',
  'canceled_at': '',
  'expand': {
    'activity_type': {'name': 'Ordinária'},
    'global_cause': {'name': 'Juventude'},
    'attendance_via_activity': [
      {'id': 'x1'},
      {'id': 'x2'},
    ],
  },
};

void main() {
  late FakePocketBase fake;
  late PocketBaseActivityRemoteDataSource source;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    fake.client.authStore.save('t', RecordModel.fromJson({'id': 'u1', 'collectionName': 'users'}));
    source = PocketBaseActivityRemoteDataSource(() => fake.client);
  }

  Map<String, dynamic> attendanceRow(String id, String member) => {
    ..._base('attendance', id),
    'member': member,
  };

  test('listTypes filters by club and offered, sorted by name', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([_type('t1')])));
    await source.listTypes('c1', onlyOffered: true);

    expect(fake.lastCall.method, 'GET');
    expect(fake.lastCall.uri.path, '/api/collections/activity_type/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.filter, contains('archived_at = ""'));
    expect(fake.lastCall.sort, 'name');

    await source.listTypes('c1', onlyOffered: false);
    expect(fake.lastCall.filter, isNot(contains('archived_at')));
  });

  test('createType and updateType send description always', () async {
    build((_) => FakePocketBase.json(_type('t1')));
    await source.createType(clubId: 'c1', name: 'Ordinária', defaultPoints: 10, description: 'd');
    expect(fake.lastCall.method, 'POST');
    expect(fake.lastCall.body, {'club': 'c1', 'name': 'Ordinária', 'description': 'd', 'default_points': 10});

    await source.updateType(id: 't1', name: 'Ordinária', defaultPoints: 10);
    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '/api/collections/activity_type/records/t1');
    expect((fake.lastCall.body! as Map)['description'], '');
  });

  test('archiveType and restoreType patch archived_at', () async {
    build((_) => FakePocketBase.json(_type('t1')));
    await source.archiveType('t1');
    expect(fake.lastCall.method, 'PATCH');
    expect(((fake.lastCall.body! as Map)['archived_at'] as String), matches(RegExp(_instant)));

    await source.restoreType('t1');
    expect(fake.lastCall.body, {'archived_at': ''});
  });

  test('listByYear queries the year with expand and fields', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([_activity('a1')])));
    final list = await source.listByYear('c1', 2026);

    expect(fake.lastCall.uri.path, '/api/collections/activity/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.filter, contains('lions_year = 2026'));
    expect(fake.lastCall.sort, '-date');
    expect(fake.lastCall.expand, 'activity_type,global_cause,attendance_via_activity');
    expect(fake.lastCall.fields, contains('expand.attendance_via_activity.id'));
    final entity = list.single.toEntity();
    expect(entity.typeName, 'Ordinária');
    expect(entity.globalCauseName, 'Juventude');
    expect(entity.attendanceCount, 2);
  });

  test('byId expands and maps 404 to NotFoundException', () async {
    build((_) => FakePocketBase.json(_activity('a1')));
    await source.byId('a1');
    expect(fake.lastCall.uri.path, '/api/collections/activity/records/a1');
    expect(fake.lastCall.expand, isNotNull);

    build((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));
    await expectLater(source.byId('x'), throwsA(isA<NotFoundException>()));
  });

  test('create sends club, creator, Lions year and empty optionals', () async {
    build((_) => FakePocketBase.json(_activity('a1')));
    await source.create(
      clubId: 'c1',
      activityTypeId: 't1',
      name: 'Reunião',
      date: DateTime(2026, 6, 30),
      points: 10,
    );

    expect(fake.lastCall.method, 'POST');
    final body = fake.lastCall.body! as Map;
    expect(body['club'], 'c1');
    expect(body['created_by'], 'u1');
    expect(body['lions_year'], 2025);
    expect(body['date'], '2026-06-30 00:00:00.000Z');
    expect(body['note'], '');
    expect(body['global_cause'], '');
  });

  test('update omits club and created_by', () async {
    build((_) => FakePocketBase.json(_activity('a1')));
    await source.update(
      id: 'a1',
      activityTypeId: 't1',
      name: 'Reunião',
      date: DateTime(2026, 8, 5),
      points: 10,
    );

    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '/api/collections/activity/records/a1');
    final body = fake.lastCall.body! as Map;
    expect(body.containsKey('club'), isFalse);
    expect(body.containsKey('created_by'), isFalse);
    expect(body['lions_year'], 2026);
  });

  test('cancel patches canceled_at and canceled_by', () async {
    build((_) => FakePocketBase.json(_activity('a1')));
    await source.cancel('a1');

    final body = fake.lastCall.body! as Map;
    expect(body['canceled_at'] as String, matches(RegExp(_instant)));
    expect(body['canceled_by'], 'u1');
  });

  test('attendanceOf returns the member set', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([attendanceRow('r1', 'm1'), attendanceRow('r2', 'm2')])));
    final members = await source.attendanceOf('a1');

    expect(fake.lastCall.uri.path, '/api/collections/attendance/records');
    expect(fake.lastCall.filter, contains('activity = "a1"'));
    expect(members, {'m1', 'm2'});
  });

  test('saveAttendance sends deletes then creates in one batch', () async {
    build((call) {
      if (call.uri.path == '/api/batch') {
        return FakePocketBase.json([
          {'status': 204},
          {'status': 200, 'body': attendanceRow('r3', 'm3')},
        ]);
      }
      return FakePocketBase.json(FakePocketBase.listPage([attendanceRow('r1', 'm1'), attendanceRow('r2', 'm2')]));
    });
    await source.saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'m2', 'm3'});

    expect(fake.calls, hasLength(2));
    expect(fake.calls.first.method, 'GET');
    final requests = fake.lastCall.batchRequests;
    expect(requests, hasLength(2));
    expect(requests[0]['method'], 'DELETE');
    expect(requests[0]['url'], contains('attendance/records/r1'));
    expect(requests[1]['method'], 'POST');
    expect(requests[1]['body'], {'club': 'c1', 'activity': 'a1', 'member': 'm3'});
  });

  test('saveAttendance with no change sends no batch', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([attendanceRow('r1', 'm1')])));
    await source.saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'m1'});

    expect(fake.calls, hasLength(1));
  });

  test('saveAttendance deletes every duplicate row of an unmarked member', () async {
    build((call) {
      if (call.uri.path == '/api/batch') {
        return FakePocketBase.json([
          {'status': 204},
          {'status': 204},
        ]);
      }
      return FakePocketBase.json(FakePocketBase.listPage([attendanceRow('r1', 'm1'), attendanceRow('r1b', 'm1')]));
    });
    await source.saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {});

    final urls = fake.lastCall.batchRequests.map((request) => request['url'] as String).toList();
    expect(urls, hasLength(2));
    expect(urls[0], contains('attendance/records/r1'));
    expect(urls[1], contains('attendance/records/r1b'));
  });

  test('saveAttendance maps a batch failure to PermissionDeniedException', () async {
    build((call) {
      if (call.uri.path == '/api/batch') {
        return FakePocketBase.json(FakePocketBase.batchError(0, FakePocketBase.errorBody(400)), status: 400);
      }
      return FakePocketBase.json(FakePocketBase.listPage(const []));
    });
    await expectLater(
      source.saveAttendance(clubId: 'c1', activityId: 'a1', presentMemberIds: {'m1'}),
      throwsA(isA<PermissionDeniedException>()),
    );
  });

  test('attendeesByActivity groups sorted names by activity', () async {
    Map<String, dynamic> row(String activity, String first, String last) => {
      ..._base('attendance', 'r$first'),
      'activity': activity,
      'expand': {
        'member': {'first_name': first, 'last_name': last},
      },
    };
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          row('a1', 'Carlos', 'Souza'),
          row('a1', 'Ana', 'Costa'),
          row('a2', 'Bia', 'Lima'),
          {..._base('attendance', 'rx'), 'activity': 'a2'},
        ]),
      ),
    );
    final result = await source.attendeesByActivity('c1', 2026);

    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.filter, contains('activity.lions_year = 2026'));
    expect(fake.lastCall.expand, 'member');
    expect(result, {
      'a1': ['Ana Costa', 'Carlos Souza'],
      'a2': ['Bia Lima'],
    });
  });

  test('attendancesOfYear returns the pairs', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          {...attendanceRow('r1', 'm1'), 'activity': 'a1'},
        ]),
      ),
    );
    final result = await source.attendancesOfYear('c1', 2026);

    expect(fake.lastCall.filter, contains('activity.lions_year = 2026'));
    expect(fake.lastCall.fields, 'id,activity,member');
    expect(result.single.toEntity().memberId, 'm1');
    expect(result.single.toEntity().activityId, 'a1');
  });

  test('listGlobalCauses filters archived and sorts by name', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          {..._base('global_cause', 'g1'), 'name': 'Visão', 'archived_at': ''},
        ]),
      ),
    );
    final causes = await source.listGlobalCauses();

    expect(fake.lastCall.uri.path, '/api/collections/global_cause/records');
    expect(fake.lastCall.filter, 'archived_at = ""');
    expect(fake.lastCall.sort, 'name');
    expect(causes.single.name, 'Visão');
  });

  test('status 0 maps to NetworkException', () async {
    build((_) => FakePocketBase.json({}, status: 0));
    await expectLater(source.listGlobalCauses(), throwsA(isA<NetworkException>()));
  });
}
