import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockLegacy extends Mock implements ClubRemoteDataSource {}

String _token() {
  String part(Map<String, Object?> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.sig';
}

final _at = DateTime.utc(2026, 10, 21, 12);

void main() {
  late FakePocketBase fake;
  late PocketBaseClubRemoteDataSource source;

  void build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    final pb = fake.client;
    pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': 'users'}));
    source = PocketBaseClubRemoteDataSource(() => pb, legacy: _MockLegacy.new);
  }

  ClubInvite invite() => ClubInvite(
    code: 'LIONS-ABCD2345',
    kind: InviteKind.partner,
    role: ClubRole.secretary,
    clubId: 'c1',
    clubName: 'Lions X',
    expiresAt: _at.add(const Duration(days: 7)),
    createdAt: _at,
  );

  test('transferAccess patches only the member of the access', () async {
    build((_) => FakePocketBase.json({'id': 'ac2', 'collectionName': 'club_access'}));

    await source.transferAccess(accessId: 'ac2', memberId: 'm9', authUserId: 'u2');

    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '/api/collections/club_access/records/ac2');
    expect(fake.lastCall.body, {'member': 'm9'});
  });

  group('pendingPartnerInvites', () {
    test('filters by club, partner kind, unclaimed and unrevoked', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.listPage([
            {'id': 'ab23cd45', 'role': 'secretary', 'expires_at': '2026-10-28 12:00:00.000Z', 'claimed_at': ''},
          ]),
        ),
      );

      final pending = await source.pendingPartnerInvites('c1');

      expect(fake.lastCall.uri.path, '/api/collections/club_invite/records');
      final filter = fake.lastCall.filter!;
      expect(filter, contains('c1'));
      expect(filter, contains('partner'));
      expect(filter, contains('claimed_at = ""'));
      expect(filter, contains('revoked_at = ""'));
      expect(fake.lastCall.sort, '-created');
      expect(pending.single.role, 'secretary');
      expect(pending.single.claimedAt, isNull);
    });
  });

  group('savePartnerInvite', () {
    test('revokes the old ones and creates the new one in one batch', () async {
      build((_) => FakePocketBase.json(const []));

      await source.savePartnerInvite(invite(), createdBy: 'u1', revokeRecordIds: const ['old1', 'old2']);

      expect(fake.calls, hasLength(1));
      final requests = fake.lastCall.batchRequests;
      expect(
        [for (final r in requests) '${r['method']} ${r['url']}'],
        [
          'PATCH /api/collections/club_invite/records/old1',
          'PATCH /api/collections/club_invite/records/old2',
          'POST /api/collections/club_invite/records',
        ],
      );
      expect((requests.first['body'] as Map).keys, ['revoked_at']);
      expect((requests.last['body'] as Map)['created_by'], 'u1');
    });

    test('without old invites sends only the create', () async {
      build((_) => FakePocketBase.json(const []));

      await source.savePartnerInvite(invite(), createdBy: 'u1');

      expect(fake.lastCall.batchRequests, hasLength(1));
    });

    test('repeated code is a DuplicateException on id', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.batchError(0, FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('id'))),
          status: 400,
        ),
      );

      await expectLater(
        source.savePartnerInvite(invite(), createdBy: 'u1'),
        throwsA(isA<DuplicateException>().having((e) => e.field, 'field', 'id')),
      );
    });
  });

  group('revokeInvites', () {
    test('empty list sends nothing', () async {
      build((_) => FakePocketBase.json(const []));

      await source.revokeInvites(const [], _at);

      expect(fake.calls, isEmpty);
    });

    test('patches only revoked_at on each invite in one batch', () async {
      build((_) => FakePocketBase.json(const []));

      await source.revokeInvites(const ['a', 'b'], _at);

      final requests = fake.lastCall.batchRequests;
      expect(requests, hasLength(2));
      for (final r in requests) {
        expect(r['method'], 'PATCH');
        expect((r['body'] as Map).keys, ['revoked_at']);
      }
    });
  });

  group('loginOf', () {
    test('returns the email prefix', () async {
      build((_) => FakePocketBase.json({'id': 'u2', 'email': '69999990002@clube.invalid'}));

      expect(await source.loginOf('u2'), '69999990002');
      expect(fake.lastCall.uri.path, '/api/collections/users/records/u2');
      expect(fake.lastCall.fields, 'id,email');
    });

    test('empty or malformed email is NotFoundException', () async {
      build((_) => FakePocketBase.json({'id': 'u2', 'email': ''}));
      await expectLater(source.loginOf('u2'), throwsA(isA<NotFoundException>()));

      build((_) => FakePocketBase.json({'id': 'u2', 'email': '@clube.invalid'}));
      await expectLater(source.loginOf('u2'), throwsA(isA<NotFoundException>()));
    });
  });

  test('resetPassword sets the login as password and flags the account', () async {
    build((_) => FakePocketBase.json({'id': 'u2', 'collectionName': 'users'}));

    await source.resetPassword(userId: 'u2', login: '69999990002');

    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '/api/collections/users/records/u2');
    expect(fake.lastCall.body, {
      'password': '69999990002',
      'passwordConfirm': '69999990002',
      'must_change_password': true,
    });
  });
}
