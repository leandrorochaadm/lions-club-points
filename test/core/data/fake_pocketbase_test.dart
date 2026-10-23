import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../helpers/fake_pocketbase.dart';

class _Source with RemoteDataSource {}

void main() {
  test('getFullList records filter, query, method and path', () async {
    final fake = FakePocketBase();
    await fake.client
        .collection('member')
        .getFullList(
          filter: fake.client.filter('club = {:club}', {'club': 'abc'}),
          query: {'slug': 'modelo'},
        );

    expect(fake.calls, hasLength(1));
    expect(fake.lastCall.method, 'GET');
    expect(fake.lastCall.uri.path, '/api/collections/member/records');
    expect(fake.lastCall.filter, contains('club = "abc"'));
    expect(fake.lastCall.query['slug'], 'modelo');
  });

  test('createBatch records the sub-requests in order', () async {
    final fake = FakePocketBase(onRequest: (_) => FakePocketBase.json(<Object?>[]));
    final batch = fake.client.createBatch();
    batch.collection('club').create(body: {'name': 'a'});
    batch.collection('member').create(body: {'name': 'b'});
    await batch.send();

    expect(fake.lastCall.uri.path, '/api/batch');
    expect(fake.lastCall.batchRequests.map((r) => (r['body'] as Map)['name']), ['a', 'b']);
  });

  group('with RemoteDataSource.run', () {
    test('batch with a repeated CNPJ is DuplicateException', () async {
      final fake = FakePocketBase(
        onRequest: (_) => FakePocketBase.json(
          FakePocketBase.batchError(
            0,
            FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('cnpj')),
          ),
          status: 400,
        ),
      );
      final batch = fake.client.createBatch();
      batch.collection('club').create(body: {'cnpj': '1'});

      await expectLater(
        _Source().run(batch.send),
        throwsA(isA<DuplicateException>().having((e) => e.field, 'field', 'cnpj')),
      );
    });

    test('404 on getOne is NotFoundException', () async {
      final fake = FakePocketBase(
        onRequest: (_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404),
      );
      await expectLater(
        _Source().run(() => fake.client.collection('club').getOne('x')),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('a transport failure is NetworkException', () async {
      final pb = PocketBase(
        FakePocketBase.baseUrl,
        httpClientFactory: () => MockClient((_) async => throw http.ClientException('Failed to fetch')),
      );
      await expectLater(
        _Source().run(() => pb.collection('club').getOne('x')),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
