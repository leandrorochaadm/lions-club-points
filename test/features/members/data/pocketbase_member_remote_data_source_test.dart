import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/members/data/datasources/pocketbase_member_remote_data_source.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;

import '../../../helpers/fake_pocketbase.dart';

const _path = '/api/collections/member/records';

Map<String, dynamic> _record(String id, String first, String last, {bool active = true}) => {
  'id': id,
  'collectionId': 'pbc_member',
  'collectionName': 'member',
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  'club': 'c1',
  'first_name': first,
  'last_name': last,
  'active': active,
};

void main() {
  late FakePocketBase fake;
  late PocketBaseMemberRemoteDataSource source;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    source = PocketBaseMemberRemoteDataSource(() => fake.client);
  }

  test('list filters by club and sorts by name', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([_record('m1', 'Ana', 'Costa', active: false)])));
    final members = await source.list('c1');

    expect(fake.lastCall.method, 'GET');
    expect(fake.lastCall.uri.path, _path);
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.sort, 'first_name,last_name');
    expect(members.single.clubId, 'c1');
    expect(members.single.active, isFalse);
  });

  test('add posts the body with active true', () async {
    build((_) => FakePocketBase.json(_record('m1', 'Ana', 'Costa')));
    final member = await source.add(clubId: 'c1', firstName: 'Ana', lastName: 'Costa');

    expect(fake.lastCall.method, 'POST');
    expect(fake.lastCall.uri.path, _path);
    expect(fake.lastCall.body, {'club': 'c1', 'first_name': 'Ana', 'last_name': 'Costa', 'active': true});
    expect(member.id, 'm1');
  });

  test('addMany skips existing and duplicate names, one batch', () async {
    build((call) {
      if (call.uri.path == '/api/batch') {
        return FakePocketBase.json([
          {'status': 200, 'body': _record('m2', 'Carlos', 'Souza')},
        ]);
      }
      return FakePocketBase.json(FakePocketBase.listPage([_record('m1', 'Ana', 'Costa')]));
    });
    final created = await source.addMany(
      clubId: 'c1',
      names: [
        (firstName: 'Ana', lastName: 'Costa'),
        (firstName: 'Carlos', lastName: 'Souza'),
        (firstName: 'Carlos', lastName: 'Souza'),
      ],
    );

    expect(fake.calls, hasLength(2));
    expect(fake.calls.first.method, 'GET');
    final requests = fake.calls.last.batchRequests;
    expect(requests, hasLength(1));
    expect(requests.single['method'], 'POST');
    expect(requests.single['url'], contains('member/records'));
    expect(requests.single['body'], {'club': 'c1', 'first_name': 'Carlos', 'last_name': 'Souza', 'active': true});
    expect(created.single.id, 'm2');
  });

  test('addMany with everything existing sends no batch', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage([_record('m1', 'Ana', 'Costa')])));
    final created = await source.addMany(clubId: 'c1', names: [(firstName: 'Ana', lastName: 'Costa')]);

    expect(created, isEmpty);
    expect(fake.calls, hasLength(1));
  });

  test('rename and setActive patch only their fields', () async {
    build((_) => FakePocketBase.json(_record('m1', 'Ana', 'Lima')));
    await source.rename(memberId: 'm1', firstName: 'Ana', lastName: 'Lima');
    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '$_path/m1');
    expect(fake.lastCall.body, {'first_name': 'Ana', 'last_name': 'Lima'});

    await source.setActive(memberId: 'm1', active: false);
    expect(fake.lastCall.body, {'active': false});
  });

  test('errors are mapped', () async {
    build((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));
    await expectLater(source.rename(memberId: 'x', firstName: 'A', lastName: 'B'), throwsA(isA<NotFoundException>()));

    build((call) {
      if (call.uri.path == '/api/batch') {
        return FakePocketBase.json(
          FakePocketBase.batchError(0, FakePocketBase.errorBody(400)),
          status: 400,
        );
      }
      return FakePocketBase.json(FakePocketBase.listPage(const []));
    });
    await expectLater(
      source.addMany(clubId: 'c1', names: [(firstName: 'A', lastName: 'B')]),
      throwsA(isA<PermissionDeniedException>()),
    );

    build((_) => FakePocketBase.json({}, status: 0));
    await expectLater(source.list('c1'), throwsA(isA<Exception>()));
  });

  test('model reads record and builds bodies', () {
    final model = MemberModel.fromRecord(RecordModel.fromJson(_record('m1', 'Ana', 'Costa', active: false)));
    expect(model.toEntity().isOutOfDispute, isTrue);
    expect(MemberModel.createBody(clubId: 'c1', firstName: 'A', lastName: 'B')['active'], isTrue);
  });
}
