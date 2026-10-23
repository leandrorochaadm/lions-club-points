import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/datasources/club_directory_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_directory_repository_impl.dart';

import '../../../helpers/fake_pocketbase.dart';

Map<String, dynamic> _club(String id, String name, {String blockedAt = ''}) => {
  'id': id,
  'collectionId': 'pbc_club',
  'collectionName': 'club',
  'created': '2026-01-01 10:00:00.000Z',
  'updated': '2026-01-01 10:00:00.000Z',
  'name': name,
  'slug': 's-$id',
  'blocked_at': blockedAt,
};

ClubDirectoryRepositoryImpl _repo(FakePocketBase fake) =>
    ClubDirectoryRepositoryImpl(ClubDirectoryRemoteDataSource(() => fake.client));

void main() {
  test('should list every club sorted by name', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          _club('a', 'Alfa'),
          _club('b', 'Beta', blockedAt: '2026-03-01 12:00:00.000Z'),
        ]),
      ),
    );

    final clubs = (await _repo(fake).allClubs()).valueOrNull!;

    expect(fake.lastCall.method, 'GET');
    expect(fake.lastCall.uri.path, '/api/collections/club/records');
    expect(fake.lastCall.sort, 'name');
    expect(fake.lastCall.filter, isNull);
    expect(clubs.map((c) => c.name), ['Alfa', 'Beta']);
    expect(clubs.first.blockedAt, isNull);
    expect(clubs.last.blockedAt, DateTime.utc(2026, 3, 1, 12));
    expect(clubs.last.slug, 's-b');
  });

  test('should map network and permission errors', () async {
    final network = FakePocketBase(onRequest: (_) => throw Exception('offline'));
    expect((await _repo(network).allClubs()).failureOrNull, isA<NetworkFailure>());

    final denied = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(FakePocketBase.errorBody(403), status: 403),
    );
    expect((await _repo(denied).allClubs()).failureOrNull, isA<PermissionDenied>());
  });
}
