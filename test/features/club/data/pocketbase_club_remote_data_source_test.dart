import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockLegacy extends Mock implements ClubRemoteDataSource {}

String _token() {
  String part(Map<String, Object?> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'none'})}.${part({'exp': exp})}.sig';
}

Map<String, dynamic> _rec(String collection, Map<String, dynamic> data) => {
  'id': 'r1',
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  ...data,
};

FakePbHandler _page(String collection, List<Map<String, dynamic>> items) =>
    (_) => FakePocketBase.json(FakePocketBase.listPage([for (final item in items) _rec(collection, item)]));

void main() {
  late FakePocketBase fake;
  late PocketBaseClubRemoteDataSource source;
  late _MockLegacy legacy;

  void build(FakePbHandler handler, {String? collection = 'users'}) {
    fake = FakePocketBase(onRequest: handler);
    legacy = _MockLegacy();
    final pb = fake.client;
    if (collection != null) {
      pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': collection}));
    }
    source = PocketBaseClubRemoteDataSource(
      () => pb,
      legacy: () => legacy,
      now: () => DateTime.utc(2027, 6, 30, 23, 59),
    );
  }

  group('currentClub', () {
    test('reads the club through the access of the user', () async {
      build(
        _page('club_access', [
          {
            'club': 'c1',
            'user': 'u1',
            'expand': {
              'club': {'id': 'c1', 'name': 'Lions A', 'slug': 'lions-a', 'blocked_at': ''},
            },
          },
        ]),
      );
      final club = await source.currentClub();

      expect(fake.lastCall.uri.path, '/api/collections/club_access/records');
      expect(fake.lastCall.filter, contains('user = "u1"'));
      expect(fake.lastCall.expand, 'club');
      expect(fake.lastCall.query['perPage'], '1');
      expect(club.slug, 'lions-a');
    });

    test('empty list is not found', () async {
      build(_page('club_access', []));

      await expectLater(source.currentClub(), throwsA(isA<NotFoundException>()));
    });

    test('missing expand is not found', () async {
      build(
        _page('club_access', [
          {'club': 'c1', 'user': 'u1'},
        ]),
      );

      await expectLater(source.currentClub(), throwsA(isA<NotFoundException>()));
    });

    test('no session fails before any request', () async {
      build(_page('club_access', []), collection: null);

      await expectLater(source.currentClub(), throwsA(isA<AuthenticationException>()));
      expect(fake.calls, isEmpty);
    });
  });

  group('public club reads', () {
    final snapshot = {
      'club': 'c1',
      'name': 'Lions A',
      'points_table': <Object>[],
      'years': [2026, 2025],
    };

    test('bySlug sends the slug in the query and no superuser filter', () async {
      build(_page('public_club', [snapshot]));
      final club = await source.bySlug('s');

      expect(fake.lastCall.uri.path, '/api/collections/public_club/records');
      expect(fake.lastCall.query['slug'], 's');
      expect(fake.lastCall.filter ?? '', isNot(contains('club.slug')));
      expect(club.id, 'c1');
      expect(club.name, 'Lions A');
      expect(club.slug, 's');
    });

    test('bySlug empty is not found', () async {
      build(_page('public_club', []));

      await expectLater(source.bySlug('s'), throwsA(isA<NotFoundException>()));
    });

    test('bySlug as superuser adds the club filter', () async {
      build(_page('public_club', [snapshot]), collection: '_superusers');
      await source.bySlug('s');

      expect(fake.lastCall.filter, contains('club.slug = "s"'));
      expect(fake.lastCall.filter, contains('club.blocked_at'));
    });

    test('publicYearsWithActivity reads the years of the snapshot', () async {
      build(_page('public_club', [snapshot]));

      expect(await source.publicYearsWithActivity('s'), [2026, 2025]);
      expect(fake.lastCall.query['slug'], 's');
    });

    test('publicYearsWithActivity empty is an empty list', () async {
      build(_page('public_club', []));

      expect(await source.publicYearsWithActivity('s'), isEmpty);
    });

    test('publicYearStatus reads the status of the snapshot', () async {
      build(
        _page('public_year', [
          {
            'club': 'c1',
            'lions_year': 2026,
            'status': {'closed_at': '2027-06-30T23:59:00.000Z', 'reopened_at': null},
          },
        ]),
      );
      final status = await source.publicYearStatus('s', 2026);

      expect(fake.lastCall.uri.path, '/api/collections/public_year/records');
      expect(fake.lastCall.query['slug'], 's');
      expect(fake.lastCall.filter, contains('lions_year = 2026'));
      expect(status!.closedAt, DateTime.utc(2027, 6, 30, 23, 59));
    });

    test('publicYearStatus empty is null', () async {
      build(_page('public_year', []));

      expect(await source.publicYearStatus('s', 2026), isNull);
    });
  });

  group('year reads and close', () {
    test('yearsWithActivity keeps repeated years in server order', () async {
      build(
        _page('activity', [
          {'lions_year': 2025},
          {'lions_year': 2026},
          {'lions_year': 2025},
        ]),
      );

      expect(await source.yearsWithActivity('c1'), [2025, 2026, 2025]);
      expect(fake.lastCall.uri.path, '/api/collections/activity/records');
      expect(fake.lastCall.filter, contains('club = "c1"'));
      expect(fake.lastCall.fields, 'lions_year');
    });

    test('yearStatus filters by club and year', () async {
      build(
        _page('lions_year_status', [
          {'closed_at': '2027-06-30 23:59:00.000Z', 'reopened_at': ''},
        ]),
      );
      final status = await source.yearStatus('c1', 2026);

      expect(fake.lastCall.uri.path, '/api/collections/lions_year_status/records');
      expect(fake.lastCall.filter, allOf(contains('club = "c1"'), contains('lions_year = 2026')));
      expect(status!.closedAt, isNotNull);
    });

    test('yearStatus empty is null', () async {
      build(_page('lions_year_status', []));

      expect(await source.yearStatus('c1', 2026), isNull);
    });

    test('closeYear creates the record when there is none', () async {
      build((call) {
        if (call.method == 'GET') return FakePocketBase.json(FakePocketBase.listPage([]));
        return FakePocketBase.json(_rec('lions_year_status', {}));
      });
      await source.closeYear('c1', 2026);

      expect(fake.lastCall.method, 'POST');
      expect(fake.lastCall.uri.path, '/api/collections/lions_year_status/records');
      expect(fake.lastCall.body, {
        'club': 'c1',
        'lions_year': 2026,
        'closed_at': '2027-06-30 23:59:00.000Z',
        'closed_by': 'u1',
      });
    });

    test('closeYear patches only closed_at and closed_by when it exists', () async {
      build((call) {
        if (call.method == 'GET') {
          return FakePocketBase.json(
            FakePocketBase.listPage([
              _rec('lions_year_status', {'id': 'ys1'}),
            ]),
          );
        }
        return FakePocketBase.json(_rec('lions_year_status', {'id': 'ys1'}));
      });
      await source.closeYear('c1', 2026);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.uri.path, '/api/collections/lions_year_status/records/ys1');
      expect(fake.lastCall.body, {'closed_at': '2027-06-30 23:59:00.000Z', 'closed_by': 'u1'});
    });

    test('closeYear retries as update when create is a duplicate', () async {
      var searches = 0;
      build((call) {
        if (call.method == 'GET') {
          searches++;
          return FakePocketBase.json(
            FakePocketBase.listPage(
              searches == 1
                  ? []
                  : [
                      _rec('lions_year_status', {'id': 'ys1'}),
                    ],
            ),
          );
        }
        if (call.method == 'POST') {
          return FakePocketBase.json(
            FakePocketBase.errorBody(400, data: FakePocketBase.notUnique('club')),
            status: 400,
          );
        }
        return FakePocketBase.json(_rec('lions_year_status', {'id': 'ys1'}));
      });
      await source.closeYear('c1', 2026);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.uri.path, endsWith('/ys1'));
    });

    test('closeYear without session fails before any request', () async {
      build(_page('lions_year_status', []), collection: null);

      await expectLater(source.closeYear('c1', 2026), throwsA(isA<AuthenticationException>()));
      expect(fake.calls, isEmpty);
    });
  });

  group('accesses', () {
    test('maps the legacy row with the member name', () async {
      build(
        _page('club_access', [
          {
            'id': 'a1',
            'club': 'c1',
            'role': 'president',
            'member': 'm1',
            'user': 'u1',
            'expand': {
              'member': {'id': 'm1', 'first_name': 'Maria', 'last_name': 'Silva'},
            },
          },
          {'id': 'a2', 'club': 'c1', 'role': 'secretary', 'member': '', 'user': ''},
        ]),
      );
      final rows = await source.accesses('c1');

      expect(fake.lastCall.filter, contains('club = "c1"'));
      expect(fake.lastCall.expand, 'member');
      expect(fake.lastCall.fields, contains('expand.member.first_name'));
      expect(rows.first, {
        'id': 'a1',
        'club_id': 'c1',
        'role': 'president',
        'member_id': 'm1',
        'auth_user_id': 'u1',
        'member': {'first_name': 'Maria', 'last_name': 'Silva'},
      });
      expect(rows.last['member'], isNull);
      expect(rows.last['member_id'], '');
    });
  });

  group('partnerInvite', () {
    FakePbHandler twoStep({bool access = true, bool invite = true, String expiresAt = '2027-07-10 00:00:00.000Z'}) =>
        (call) {
          if (call.uri.path.contains('club_access')) {
            return FakePocketBase.json(
              FakePocketBase.listPage([
                if (access) _rec('club_access', {'club': 'c1'}),
              ]),
            );
          }
          return FakePocketBase.json(
            FakePocketBase.listPage([
              if (invite)
                _rec('club_invite', {'id': 'ab23cd', 'role': 'secretary', 'expires_at': expiresAt, 'claimed_at': ''}),
            ]),
          );
        };

    test('reads the pending partner invite of the club of the user', () async {
      build(twoStep());
      final invite = await source.partnerInvite();

      expect(fake.calls, hasLength(2));
      expect(fake.calls.first.uri.path, contains('club_access'));
      expect(fake.lastCall.uri.path, '/api/collections/club_invite/records');
      expect(fake.lastCall.filter, contains('club = "c1"'));
      expect(fake.lastCall.filter, contains('kind = "partner"'));
      expect(fake.lastCall.filter, contains('claimed_at = ""'));
      expect(fake.lastCall.filter, contains('revoked_at = ""'));
      expect(fake.lastCall.sort, '-created');
      expect(invite!.code, 'LIONS-AB23CD');
    });

    test('no access gives null without reading invites', () async {
      build(twoStep(access: false));

      expect(await source.partnerInvite(), isNull);
      expect(fake.calls, hasLength(1));
    });

    test('no session gives null without any request', () async {
      build(twoStep(), collection: null);

      expect(await source.partnerInvite(), isNull);
      expect(fake.calls, isEmpty);
    });

    test('no invite gives null', () async {
      build(twoStep(invite: false));

      expect(await source.partnerInvite(), isNull);
    });

    test('an expired invite still comes back', () async {
      build(twoStep(expiresAt: '2020-01-01 00:00:00.000Z'));

      expect(await source.partnerInvite(), isNotNull);
    });
  });

  group('delegation and errors', () {
    test('invite, registration and access reset go to the legacy source', () async {
      build(_page('club', []));
      const club = ClubModel(
        id: '',
        name: 'n',
        city: '',
        state: '',
        division: '',
        district: '',
        cnpj: '',
        address: '',
        presidentName: '',
        presidentWhatsapp: '',
        secretaryName: '',
        secretaryWhatsapp: '',
        slug: 's',
      );
      when(() => legacy.resetAccess('secretary')).thenAnswer((_) async => 'login');
      when(() => legacy.founderInvite()).thenAnswer((_) async => true);

      expect(await source.resetAccess('secretary'), 'login');
      expect(await source.founderInvite(), isTrue);
      when(() => legacy.register(club: club)).thenThrow(StateError('legacy'));
      expect(() => source.register(club: club), throwsStateError);
      verify(() => legacy.resetAccess('secretary')).called(1);
      expect(fake.calls, isEmpty);
    });

    test('status 403 is permission denied', () async {
      build((_) => FakePocketBase.json(FakePocketBase.errorBody(403), status: 403));

      await expectLater(source.yearStatus('c1', 2026), throwsA(isA<PermissionDeniedException>()));
    });

    test('a failed connection is a network error', () async {
      build((_) => throw httpFailure());

      await expectLater(source.yearStatus('c1', 2026), throwsA(isA<NetworkException>()));
    });
  });
}

Object httpFailure() => ClientException(url: Uri.parse('http://pb.test'), originalError: Exception('offline'));
