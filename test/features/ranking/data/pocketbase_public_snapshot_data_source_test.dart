import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/ranking/data/datasources/pocketbase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';

Map<String, dynamic> _rec(String collection, [Map<String, dynamic> data = const {}]) => {
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2026-01-01 00:00:00.000Z',
  'updated': '2026-01-01 00:00:00.000Z',
  ...data,
};

PocketBaseRankingRemoteDataSource _source(FakePocketBase fake) =>
    PocketBaseRankingRemoteDataSource(() => fake.client, legacy: () => throw StateError('legacy'));

const _club = PublicClubSnapshotModel(clubId: 'c1', name: 'M', pointsTable: [], years: [2026]);
const _year = PublicYearSnapshotModel(
  clubId: 'c1',
  lionsYear: 2026,
  status: YearStatusModel(),
  scores: [],
  statements: {},
);

void main() {
  test('publicClub sends the slug in the query and no filter for anonymous', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _rec('public_club', {
            'club': 'c1',
            'name': 'M',
            'years': [2026],
          }),
        ]),
      ),
    );

    final model = await _source(fake).publicClub('s');

    expect(model!.name, 'M');
    expect(fake.lastCall.uri.path, '/api/collections/public_club/records');
    expect(fake.lastCall.query['slug'], 's');
    expect(fake.lastCall.filter, isNull);
  });

  test('publicClub returns null when nothing comes back', () async {
    final fake = FakePocketBase();

    expect(await _source(fake).publicClub('s'), isNull);
  });

  test('publicYear filters by year and sends the slug', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _rec('public_year', {'club': 'c1', 'lions_year': 2026}),
        ]),
      ),
    );

    final model = await _source(fake).publicYear('s', 2026);

    expect(model!.lionsYear, 2026);
    expect(fake.lastCall.query['slug'], 's');
    expect(fake.lastCall.filter, contains('lions_year = 2026'));
    expect(fake.lastCall.filter, isNot(contains('slug')));
  });

  test('a superuser session adds the club slug and not-blocked filter', () async {
    final fake = FakePocketBase();
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));

    await _source(fake).publicClub('s');
    expect(fake.lastCall.filter, 'club.slug = "s" && club.blocked_at = ""');

    await _source(fake).publicYear('s', 2026);
    expect(fake.lastCall.filter, contains('lions_year = 2026 && club.slug = "s"'));
  });

  test('hasPublicYear filters by club and year without a slug', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(FakePocketBase.listPage([_rec('public_year')])),
    );

    expect(await _source(fake).hasPublicYear('c1', 2026), isTrue);
    expect(fake.lastCall.query.containsKey('slug'), isFalse);
    expect(fake.lastCall.filter, 'club = "c1" && lions_year = 2026');
  });

  test('hasPublicYear is false on an empty page', () async {
    expect(await _source(FakePocketBase()).hasPublicYear('c1', 2026), isFalse);
  });

  test('savePublicSnapshot creates public_club with the club id and then public_year', () async {
    final fake = FakePocketBase(
      onRequest: (call) =>
          FakePocketBase.json(call.method == 'GET' ? FakePocketBase.listPage(const []) : _rec('public_year')),
    );

    await _source(fake).savePublicSnapshot(_club, _year);

    final posts = fake.calls.where((c) => c.method == 'POST').toList();
    expect(posts.map((c) => c.uri.path), [
      '/api/collections/public_club/records',
      '/api/collections/public_year/records',
    ]);
    expect((posts[0].body! as Map)['id'], 'c1');
    expect((posts[0].body! as Map)['club'], 'c1');
    expect((posts[1].body! as Map)['club'], 'c1');
    expect((posts[1].body! as Map)['lions_year'], 2026);
    expect((posts[1].body! as Map).containsKey('id'), isFalse);
  });

  test('savePublicSnapshot updates without club or year in the body', () async {
    final fake = FakePocketBase(
      onRequest: (call) => FakePocketBase.json(
        call.method == 'GET' ? FakePocketBase.listPage([_rec('x')]) : _rec('x'),
      ),
    );

    await _source(fake).savePublicSnapshot(_club, _year);

    final patches = fake.calls.where((c) => c.method == 'PATCH').toList();
    expect(patches, hasLength(2));
    for (final patch in patches) {
      final body = patch.body! as Map;
      expect(body.containsKey('club'), isFalse);
      expect(body.containsKey('lions_year'), isFalse);
    }
  });
}
