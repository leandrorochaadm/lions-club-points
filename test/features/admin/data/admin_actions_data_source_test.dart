import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show Response;
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';

final _at = DateTime.utc(2026, 10, 21, 12);

ClubInvite _partner() => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: InviteKind.partner,
  role: ClubRole.secretary,
  clubId: 'c1',
  clubName: 'Lions X',
  expiresAt: _at.add(const Duration(days: 7)),
  createdAt: _at,
);

ClubInvite _founder({DateTime? expiresAt}) => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: InviteKind.founder,
  note: 'Nota',
  expiresAt: expiresAt ?? _at.add(const Duration(days: 30)),
  createdAt: _at,
);

void main() {
  late FakePocketBase fake;
  late AdminRemoteDataSource source;

  void build(FakePbHandler handler, {bool superuser = true}) {
    fake = FakePocketBase(onRequest: handler);
    source = AdminRemoteDataSource(() => fake.client);
    if (superuser) fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));
  }

  Response http(Object? body, [int status = 200]) => FakePocketBase.json(body, status: status);
  Response empty() => http(FakePocketBase.listPage(const []));

  test('sem sessão de superuser nada sai', () async {
    build((_) => empty(), superuser: false);
    final calls = <Future<Object?> Function()>[
      () => source.accessSlot(clubId: 'c1', role: ClubRole.president),
      () => source.saveAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm', authUserId: 'u'),
      () => source.claimedInviteRecordIds(clubId: 'c1', role: ClubRole.president),
      () => source.removeAccess(accessId: 'a', at: _at),
      () => source.upsertTerm(
        const Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'),
      ),
      () => source.pendingPartnerInvites('c1'),
      () => source.savePartnerInvite(_partner()),
      () => source.createFounderInvite(_founder()),
      () => source.inviteByCode('LIONS-AB23CD'),
      () => source.revokeInvites(['ab23cd'], _at),
    ];
    for (final call in calls) {
      await expectLater(call(), throwsA(isA<PermissionDeniedException>()));
    }
    expect(fake.calls, isEmpty);
  });

  group('accessSlot', () {
    test('cargo vago devolve nulo e filtra por clube e cargo', () async {
      build((_) => empty());

      expect(await source.accessSlot(clubId: 'c1', role: ClubRole.president), isNull);

      expect(fake.lastCall.uri.path, '/api/collections/club_access/records');
      expect(fake.lastCall.filter, allOf(contains('c1'), contains('president')));
      expect(fake.lastCall.fields, 'id,invite');
    });

    test('devolve o id e o convite de origem', () async {
      build(
        (_) => http(
          FakePocketBase.listPage([
            {'id': 'ac1', 'invite': 'ab23cd'},
          ]),
        ),
      );

      final slot = await source.accessSlot(clubId: 'c1', role: ClubRole.president);

      expect(slot, (id: 'ac1', inviteRecordId: 'ab23cd'));
    });

    test('acesso migrado não tem convite', () async {
      build(
        (_) => http(
          FakePocketBase.listPage([
            {'id': 'ac1', 'invite': ''},
          ]),
        ),
      );

      expect((await source.accessSlot(clubId: 'c1', role: ClubRole.president))!.inviteRecordId, isNull);
    });
  });

  test('saveAccess cria com a chave e o superuser como autor', () async {
    build((call) => call.method == 'GET' ? empty() : http({'id': 'ac1'}));

    await source.saveAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9');

    final body = fake.lastCall.body! as Map;
    expect(fake.lastCall.method, 'POST');
    expect(body, containsPair('club', 'c1'));
    expect(body, containsPair('role', 'president'));
    expect(body, containsPair('member', 'm3'));
    expect(body, containsPair('user', 'u9'));
    expect(body['created_by'], isNotEmpty);
  });

  test('saveAccess atualiza sem mandar o clube', () async {
    build(
      (call) => call.method == 'GET'
          ? http(
              FakePocketBase.listPage([
                {'id': 'ac1'},
              ]),
            )
          : http({'id': 'ac1'}),
    );

    await source.saveAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9');

    expect(fake.lastCall.method, 'PATCH');
    expect((fake.lastCall.body! as Map).containsKey('club'), isFalse);
  });

  test('claimedInviteRecordIds filtra reivindicados e não revogados', () async {
    build(
      (_) => http(
        FakePocketBase.listPage([
          {'id': 'aa'},
          {'id': 'bb'},
        ]),
      ),
    );

    expect(await source.claimedInviteRecordIds(clubId: 'c1', role: ClubRole.president), ['aa', 'bb']);

    expect(fake.lastCall.filter, allOf(contains('partner'), contains('claimed_at != ""'), contains('revoked_at = ""')));
  });

  group('removeAccess', () {
    test('um batch: apaga o acesso e revoga o convite sem repetir ids', () async {
      build((_) => http(const <Object>[]));

      await source.removeAccess(accessId: 'ac1', inviteRecordId: 'aa', alsoRevokeRecordIds: ['aa', 'bb'], at: _at);

      expect(fake.calls, hasLength(1));
      final requests = fake.lastCall.batchRequests;
      expect(requests.map((r) => r['method']), ['DELETE', 'PATCH', 'PATCH']);
      expect(requests[0]['url'], contains('club_access/records/ac1'));
      expect(requests[1]['url'], contains('club_invite/records/aa'));
      expect(requests[2]['url'], contains('club_invite/records/bb'));
      expect((requests[1]['body'] as Map)['revoked_at'], isNotEmpty);
    });

    test('sem convite só apaga o acesso', () async {
      build((_) => http(const <Object>[]));

      await source.removeAccess(accessId: 'ac1', at: _at);

      expect(fake.lastCall.batchRequests, hasLength(1));
    });

    test('404 vira NotFoundException', () async {
      build((_) => http(FakePocketBase.errorBody(404), 404));

      await expectLater(source.removeAccess(accessId: 'ac1', at: _at), throwsA(isA<NotFoundException>()));
    });
  });

  test('upsertTerm usa a chave clube + ano + cargo', () async {
    build((call) => call.method == 'GET' ? empty() : http({'id': 't1'}));

    await source.upsertTerm(const Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.president, memberId: 'm3'));

    expect(fake.calls.first.filter, allOf(contains('c1'), contains('2026'), contains('president')));
    expect(fake.lastCall.body, allOf(containsPair('member', 'm3'), containsPair('lions_year', 2026)));
  });

  test('pendingPartnerInvites filtra sem dono nem revogação, mais novos primeiro', () async {
    build((_) => empty());

    expect(await source.pendingPartnerInvites('c1'), isEmpty);

    expect(fake.lastCall.filter, allOf(contains('claimed_at = ""'), contains('revoked_at = ""'), contains('partner')));
    expect(fake.lastCall.sort, '-created');
  });

  group('savePartnerInvite', () {
    test('um batch: revoga os pendentes antes de criar', () async {
      build((_) => http(const <Object>[]));

      await source.savePartnerInvite(_partner(), revokeRecordIds: ['aa', 'bb']);

      final requests = fake.lastCall.batchRequests;
      expect(requests.map((r) => r['method']), ['PATCH', 'PATCH', 'POST']);
      expect(requests.last['body'], containsPair('id', 'ab23cd'));
      expect(requests.last['body'], containsPair('kind', 'partner'));
    });

    test('id repetido vira DuplicateException do campo id', () async {
      build(
        (_) => http(
          FakePocketBase.batchError(0, FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('id'))),
          400,
        ),
      );

      await expectLater(
        source.savePartnerInvite(_partner()),
        throwsA(isA<DuplicateException>().having((e) => e.field, 'field', 'id')),
      );
    });
  });

  group('createFounderInvite', () {
    test('corpo sem cargo nem clube e nota vazia quando nula', () async {
      build((_) => http({'id': 'ab23cd'}));

      await source.createFounderInvite(_founder());

      final body = fake.lastCall.body! as Map;
      expect(body, containsPair('id', 'ab23cd'));
      expect(body, containsPair('kind', 'founder'));
      expect(body, containsPair('note', 'Nota'));
      expect(body.containsKey('role'), isFalse);
      expect(body.containsKey('club'), isFalse);
    });

    test('prazo nulo lança ArgumentError', () async {
      build((_) => http({}));
      final invite = _founder().copyWith(expiresAt: null);

      await expectLater(source.createFounderInvite(invite), throwsA(anything));
      expect(fake.calls, isEmpty);
    });
  });

  group('inviteByCode', () {
    test('código inexistente devolve nulo, sem 404', () async {
      build((_) => empty());

      expect(await source.inviteByCode('LIONS-AB23CD'), isNull);

      expect(fake.lastCall.filter, contains('ab23cd'));
    });

    test('devolve o convite', () async {
      build(
        (_) => http(
          FakePocketBase.listPage([
            {
              'id': 'ab23cd',
              'kind': 'founder',
              'created': '2026-10-21 12:00:00.000Z',
              'expires_at': '2026-11-20 12:00:00.000Z',
            },
          ]),
        ),
      );

      final invite = await source.inviteByCode('LIONS-AB23CD');

      expect(invite!.toEntity().code, 'LIONS-AB23CD');
    });
  });

  group('revokeInvites', () {
    test('lista vazia não faz pedido', () async {
      build((_) => empty());

      await source.revokeInvites(const [], _at);

      expect(fake.calls, isEmpty);
    });

    test('um batch com um update por convite', () async {
      build((_) => http(const <Object>[]));

      await source.revokeInvites(['aa', 'bb'], _at);

      expect(fake.lastCall.batchRequests.map((r) => r['method']), ['PATCH', 'PATCH']);
    });

    test('rede fora vira NetworkException', () async {
      build((_) => throw ClientException(isAbort: false, originalError: 'x'));

      await expectLater(source.revokeInvites(['aa'], _at), throwsA(isA<NetworkException>()));
    });
  });
}
