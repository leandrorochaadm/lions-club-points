import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/ranking/data/datasources/pocketbase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';

import '../../../helpers/fake_pocketbase.dart';

Map<String, dynamic> _base(String collection, Map<String, dynamic> extra) => {
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  ...extra,
};

void main() {
  late FakePocketBase fake;
  late PocketBaseRankingRemoteDataSource source;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    source = PocketBaseRankingRemoteDataSource(
      () => fake.client,
      legacy: () => throw StateError('legacy must not be used'),
    );
  }

  test('members filters by club and sorts by name', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _base('member', {'id': 'm1', 'club': 'c1', 'first_name': 'Ana', 'last_name': 'Costa', 'active': true}),
        ]),
      ),
    );
    final members = await source.members('c1');

    expect(fake.lastCall.uri.path, '/api/collections/member/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.sort, 'first_name,last_name');
    expect(members.single.id, 'm1');
  });

  test('member reads one record', () async {
    build(
      (_) => FakePocketBase.json(
        _base('member', {'id': 'm1', 'club': 'c1', 'first_name': 'Ana', 'last_name': 'Costa', 'active': true}),
      ),
    );
    final member = await source.member('m1');

    expect(fake.lastCall.uri.path, '/api/collections/member/records/m1');
    expect(member.clubId, 'c1');
  });

  test('accesses expands the member and keeps only needed fields', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _base('club_access', {
            'id': 'a1',
            'club': 'c1',
            'role': 'president',
            'member': 'm1',
            'user': 'u1',
            'expand': {
              'member': {'id': 'm1', 'first_name': 'Ana', 'last_name': 'Costa'},
            },
          }),
        ]),
      ),
    );
    final accesses = await source.accesses('c1');

    expect(fake.lastCall.uri.path, '/api/collections/club_access/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.expand, 'member');
    expect(fake.lastCall.fields, contains('expand.member.first_name'));
    expect(accesses.single.memberName, 'Ana Costa');
  });

  test('terms filters by club and year', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _base('term', {'id': 't1', 'club': 'c1', 'lions_year': 2025, 'role': 'president', 'member': 'm1'}),
        ]),
      ),
    );
    final terms = await source.terms('c1', 2025);

    expect(fake.lastCall.uri.path, '/api/collections/term/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.filter, contains('lions_year = 2025'));
    expect(terms.single.lionsYear, 2025);
  });

  test('pointsTable skips archived types and maps empty description to null', () async {
    build(
      (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _base('activity_type', {'id': 'x', 'name': 'Reunião', 'description': '', 'default_points': 5}),
        ]),
      ),
    );
    final rows = await source.pointsTable('c1');

    expect(fake.lastCall.uri.path, '/api/collections/activity_type/records');
    expect(fake.lastCall.filter, contains('club = "c1"'));
    expect(fake.lastCall.filter, contains('archived_at = ""'));
    expect(rows.single.description, isNull);
    expect(rows.single.points, 5);
  });

  test('server errors are mapped by run', () async {
    build((_) => FakePocketBase.json(FakePocketBase.errorBody(403), status: 403));

    await expectLater(source.members('c1'), throwsA(isA<PermissionDeniedException>()));
  });

  test('scores, statement and memberName are not served', () {
    build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));

    expect(source.scores('c1', 2026), throwsA(anything));
    expect(source.statement('m1', 2026), throwsA(anything));
    expect(source.memberName('m1'), throwsA(anything));
    expect(fake.calls, isEmpty);
  });

  test('public reads go to the legacy source', () async {
    final legacy = _LegacyStub();
    final src = PocketBaseRankingRemoteDataSource(() => fake.client, legacy: () => legacy);
    fake = FakePocketBase();

    expect(await src.publicScores('slug', 2026), isEmpty);
    expect(await src.publicPointsTable('slug'), isEmpty);
    expect(legacy.calls, ['publicScores', 'publicPointsTable']);
    expect(fake.calls, isEmpty);
  });
}

class _LegacyStub implements RankingRemoteDataSource {
  final List<String> calls = [];

  @override
  Future<List<MemberScoreModel>> publicScores(String slug, int year) async {
    calls.add('publicScores');
    return [];
  }

  @override
  Future<List<PointsTableRowModel>> publicPointsTable(String slug) async {
    calls.add('publicPointsTable');
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
