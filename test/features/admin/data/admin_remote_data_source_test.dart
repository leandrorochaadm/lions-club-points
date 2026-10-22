import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';

Map<String, dynamic> _club() => {
  'id': 'c1',
  'name': 'Lions A',
  'state': 'RO',
  'city': 'Vilhena',
  'blocked_at': '',
};

void main() {
  late FakePocketBase fake;
  late AdminRemoteDataSource source;

  void loginAsSuperuser() => fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));

  AdminRemoteDataSource build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    return source = AdminRemoteDataSource(() => fake.client, now: () => DateTime.utc(2026, 10, 21, 15));
  }

  group('porta', () {
    test('sem sessão e com sessão de usuário nada sai', () async {
      build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));
      Future<void> expectDenied() async {
        final calls = <Future<Object?> Function()>[
          source.listClubs,
          () => source.clubDetail('c1'),
          () => source.setBlocked(clubId: 'c1', blocked: true),
          () => source.reopenYear(clubId: 'c1', year: const LionsYear(2025)),
          source.listFounderInvites,
        ];
        for (final call in calls) {
          await expectLater(call(), throwsA(isA<PermissionDeniedException>()));
        }
        expect(fake.calls, isEmpty);
      }

      await expectDenied();
      fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(userRecord()));
      await expectDenied();
    });
  });

  test('listClubs conta só ativos pelo totalItems', () async {
    build((call) {
      if (call.uri.path.contains('/club/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            _club(),
            {..._club(), 'id': 'c2'},
          ]),
        );
      }
      return FakePocketBase.json(FakePocketBase.listPage(const [], totalItems: 42));
    });
    loginAsSuperuser();

    final clubs = await source.listClubs();

    expect(clubs.map((c) => c.memberCount), [42, 42]);
    expect(fake.calls.first.sort, 'name');
    final members = fake.calls.skip(1).toList();
    expect(members, hasLength(2));
    expect(members.first.uri.path, '/api/collections/member/records');
    expect(members.first.query['perPage'], '1');
    expect(members.first.filter, allOf(contains('c1'), contains('active = true')));
    expect(members.first.query['skipTotal'], isNot('true'));
  });

  test('listClubs sem clubes faz um pedido só', () async {
    build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));
    loginAsSuperuser();
    expect(await source.listClubs(), isEmpty);
    expect(fake.calls, hasLength(1));
  });

  group('clubDetail', () {
    FakePbHandler handler({bool noInvite = false, bool notFound = false}) => (call) {
      final path = call.uri.path;
      if (path == '/api/collections/club/records/c1') {
        return notFound
            ? FakePocketBase.json(FakePocketBase.errorBody(404), status: 404)
            : FakePocketBase.json(_club());
      }
      if (path.endsWith('/club_access/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            {
              'id': 'a1',
              'role': 'president',
              'member': 'm1',
              'user': 'u1',
              'expand': {
                'member': {'id': 'm1', 'first_name': 'Maria', 'last_name': 'Silva'},
                'user': {'id': 'u1', 'email': '699@clube.invalid'},
              },
            },
            {'id': 'a2', 'role': 'secretary', 'member': '', 'user': 'u2'},
          ]),
        );
      }
      if (path.endsWith('/lions_year_status/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            {'id': 's1', 'lions_year': 2025},
            {'id': 's2', 'lions_year': 2024},
          ]),
        );
      }
      if (path.endsWith('/club_invite/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage(
            noInvite
                ? const []
                : [
                    {'id': 'ab23cd', 'role': 'secretary', 'expires_at': '', 'claimed_at': ''},
                  ],
          ),
        );
      }
      return FakePocketBase.json(FakePocketBase.listPage(const []));
    };

    test('lê os cinco caminhos e monta o detalhe', () async {
      build(handler());
      loginAsSuperuser();

      final detail = await source.clubDetail('c1');

      final paths = fake.calls.map((c) => c.uri.path).toSet();
      expect(
        paths,
        containsAll([
          '/api/collections/club/records/c1',
          '/api/collections/club_access/records',
          '/api/collections/member/records',
          '/api/collections/lions_year_status/records',
          '/api/collections/club_invite/records',
        ]),
      );
      PbCall call(String name) => fake.calls.firstWhere((c) => c.uri.path == '/api/collections/$name/records');
      expect(call('club_access').expand, 'user,member');
      expect(call('member').filter, contains('active = true'));
      expect(call('lions_year_status').filter, contains('closed_at != ""'));
      expect(call('lions_year_status').sort, '-lions_year');
      expect(call('club_invite').filter, allOf(contains('kind = "partner"'), contains('claimed_at = ""')));
      expect(detail.accesses, hasLength(1));
      expect(detail.closedYears, [2025, 2024]);
      expect(detail.pendingPartnerInvite?.code, 'LIONS-AB23CD');
    });

    test('sem convite pendente', () async {
      build(handler(noInvite: true));
      loginAsSuperuser();
      expect((await source.clubDetail('c1')).pendingPartnerInvite, isNull);
    });

    test('clube inexistente é NotFoundException', () async {
      build(handler(notFound: true));
      loginAsSuperuser();
      await expectLater(source.clubDetail('c1'), throwsA(isA<NotFoundException>()));
    });
  });

  test('setBlocked grava só blocked_at', () async {
    build((_) => FakePocketBase.json(_club()));
    loginAsSuperuser();

    await source.setBlocked(clubId: 'c1', blocked: true);
    expect(fake.lastCall.method, 'PATCH');
    expect(fake.lastCall.uri.path, '/api/collections/club/records/c1');
    expect(fake.lastCall.body, {'blocked_at': '2026-10-21 15:00:00.000Z'});

    await source.setBlocked(clubId: 'c1', blocked: false);
    expect(fake.lastCall.body, {'blocked_at': ''});
  });

  group('reopenYear', () {
    test('acha o registro e reabre', () async {
      build((call) {
        if (call.method == 'GET') {
          return FakePocketBase.json(
            FakePocketBase.listPage([
              {'id': 'ys1'},
            ]),
          );
        }
        return FakePocketBase.json({'id': 'ys1'});
      });
      loginAsSuperuser();

      await source.reopenYear(clubId: 'c1', year: const LionsYear(2025));

      expect(fake.calls.first.filter, contains('lions_year = 2025'));
      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.uri.path, '/api/collections/lions_year_status/records/ys1');
      expect(fake.lastCall.body, {'closed_at': '', 'reopened_at': '2026-10-21 15:00:00.000Z'});
    });

    test('sem registro não escreve', () async {
      build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));
      loginAsSuperuser();
      await source.reopenYear(clubId: 'c1', year: const LionsYear(2025));
      expect(fake.calls, hasLength(1));
      expect(fake.calls.single.method, 'GET');
    });
  });

  test('listFounderInvites junta contato e clube pelo id do convite', () async {
    build((call) {
      final path = call.uri.path;
      if (path.endsWith('/club_invite/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            {'id': 'ab23cd', 'created': '2026-08-01 10:00:00.000Z', 'note': 'x'},
            {'id': 'zz99yy', 'created': '2026-08-02 10:00:00.000Z'},
          ]),
        );
      }
      if (path.endsWith('/club_invite_contact/records')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            {'id': 'k1', 'invite': 'ab23cd', 'first_name': 'Rita', 'last_name': 'Prado'},
          ]),
        );
      }
      return FakePocketBase.json(
        FakePocketBase.listPage([
          {'id': 'c9', 'name': 'Lions Vilhena', 'founder_invite': 'ab23cd'},
        ]),
      );
    });
    loginAsSuperuser();

    final invites = await source.listFounderInvites();

    expect(fake.calls, hasLength(3));
    expect(fake.calls.map((c) => c.filter), contains(contains('kind = "founder"')));
    expect(fake.calls.map((c) => c.filter), contains('founder_invite != ""'));
    final first = invites.first.toEntity();
    expect(first.personName, 'Rita Prado');
    expect(first.clubName, 'Lions Vilhena');
    final second = invites.last.toEntity();
    expect(second.personName, isNull);
    expect(second.clubId, isNull);
  });
}
