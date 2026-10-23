import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';
import 'registration_plan_fixture.dart';

class _MockLegacy extends Mock implements ClubRemoteDataSource {}

String _token() {
  String part(Map<String, Object?> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.sig';
}

void main() {
  late FakePocketBase fake;
  late PocketBaseClubRemoteDataSource source;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    final pb = fake.client;
    pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': 'users'}));
    source = PocketBaseClubRemoteDataSource(() => pb, legacy: _MockLegacy.new);
  }

  group('registerClub', () {
    test('sends one batch in the planned order', () async {
      build((_) => FakePocketBase.json(const []));

      await source.registerClub(registrationPlan());

      expect(fake.calls, hasLength(1));
      expect(fake.lastCall.uri.path, '/api/batch');
      final requests = fake.lastCall.batchRequests;
      expect(
        [for (final r in requests) '${r['method']} ${r['url']}'],
        [
          'POST /api/collections/club/records',
          'POST /api/collections/club_access/records',
          'POST /api/collections/member/records',
          'PATCH /api/collections/club_access/records/acc1',
          'POST /api/collections/term/records',
          'POST /api/collections/activity_type/records',
          'POST /api/collections/activity_type/records',
          'POST /api/collections/club_invite/records',
        ],
      );
    });

    test('the access is created without a member and patched after', () async {
      build((_) => FakePocketBase.json(const []));

      await source.registerClub(registrationPlan());

      final requests = fake.lastCall.batchRequests;
      expect((requests[1]['body'] as Map).containsKey('member'), isFalse);
      expect((requests[3]['body'] as Map)['member'], 'mem1');
    });

    test('the club request points at the founder invite', () async {
      build((_) => FakePocketBase.json(const []));

      await source.registerClub(registrationPlan());

      expect((fake.lastCall.batchRequests.first['body'] as Map)['founder_invite'], 'ab23cd');
    });

    test('unique violation on the invite id surfaces as a duplicate on id', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.batchError(7, FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('id'))),
          status: 400,
        ),
      );

      await expectLater(
        source.registerClub(registrationPlan()),
        throwsA(isA<DuplicateException>().having((e) => e.field, 'field', 'id')),
      );
    });

    test('unique violation on cnpj surfaces as a duplicate on cnpj', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.batchError(0, FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('cnpj'))),
          status: 400,
        ),
      );

      await expectLater(
        source.registerClub(registrationPlan()),
        throwsA(isA<DuplicateException>().having((e) => e.field, 'field', 'cnpj')),
      );
    });
  });

  group('inviteContact', () {
    test('reads the contact view by invite id', () async {
      build(
        (_) => FakePocketBase.json({
          'id': 'ab23cd',
          'collectionId': 'pbc_club_invite_contact',
          'collectionName': 'club_invite_contact',
          'first_name': 'Carlos',
          'last_name': 'Souza',
          'whatsapp': '(69) 99999-0002',
        }),
      );

      final contact = await source.inviteContact('ab23cd');

      expect(fake.lastCall.uri.path, '/api/collections/club_invite_contact/records/ab23cd');
      expect(contact!.firstName, 'Carlos');
    });

    test('404 is no contact', () async {
      build((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));

      expect(await source.inviteContact('ab23cd'), isNull);
    });
  });
}
