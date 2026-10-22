import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_upsert.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../helpers/fake_pocketbase.dart';

Map<String, dynamic> _rec(String id) => {
  'id': id,
  'collectionId': 'c',
  'collectionName': 'public_year',
  'created': '2026-01-01 00:00:00.000Z',
  'updated': '2026-01-01 00:00:00.000Z',
};

Future<RecordModel> _save(FakePocketBase fake, {String? createId}) => PbUpsert.save(
  fake.client.collection('public_year'),
  filter: 'club = "c1"',
  keys: {'club': 'c1'},
  fields: {'name': 'x'},
  createId: createId,
);

void main() {
  test('updates without keys when the record exists', () async {
    final fake = FakePocketBase(
      onRequest: (call) =>
          FakePocketBase.json(call.method == 'GET' ? FakePocketBase.listPage([_rec('r1')]) : _rec('r1')),
    );
    await _save(fake);

    expect(fake.calls.map((c) => c.method), ['GET', 'PATCH']);
    expect(fake.lastCall.body, {'name': 'x'});
    expect(fake.calls.first.filter, 'club = "c1"');
  });

  test('creates with keys and id when missing', () async {
    final fake = FakePocketBase(
      onRequest: (call) => FakePocketBase.json(call.method == 'GET' ? FakePocketBase.listPage(const []) : _rec('c1')),
    );
    await _save(fake, createId: 'c1');

    expect(fake.calls.map((c) => c.method), ['GET', 'POST']);
    expect(fake.lastCall.body, {'club': 'c1', 'name': 'x', 'id': 'c1'});
  });

  test('creates without id when createId is null', () async {
    final fake = FakePocketBase(
      onRequest: (call) => FakePocketBase.json(call.method == 'GET' ? FakePocketBase.listPage(const []) : _rec('n')),
    );
    await _save(fake);

    expect((fake.lastCall.body! as Map).containsKey('id'), isFalse);
  });

  test('a duplicate on create searches again and updates', () async {
    var gets = 0;
    final fake = FakePocketBase(
      onRequest: (call) {
        switch (call.method) {
          case 'GET':
            gets++;
            return FakePocketBase.json(FakePocketBase.listPage(gets == 1 ? const [] : [_rec('r1')]));
          case 'POST':
            return FakePocketBase.json(
              FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('club')),
              status: 400,
            );
          default:
            return FakePocketBase.json(_rec('r1'));
        }
      },
    );
    await _save(fake);

    expect(fake.calls.map((c) => c.method), ['GET', 'POST', 'GET', 'PATCH']);
  });

  test('a duplicate with no record on the second search rethrows', () async {
    final fake = FakePocketBase(
      onRequest: (call) => call.method == 'POST'
          ? FakePocketBase.json(FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('club')), status: 400)
          : FakePocketBase.json(FakePocketBase.listPage(const [])),
    );

    await expectLater(_save(fake), throwsA(isA<ClientException>()));
  });

  test('another error on create is rethrown without a second search', () async {
    final fake = FakePocketBase(
      onRequest: (call) => call.method == 'POST'
          ? FakePocketBase.json(FakePocketBase.errorBody(500), status: 500)
          : FakePocketBase.json(FakePocketBase.listPage(const [])),
    );

    await expectLater(_save(fake), throwsA(isA<ClientException>()));
    expect(fake.calls.map((c) => c.method), ['GET', 'POST']);
  });
}
