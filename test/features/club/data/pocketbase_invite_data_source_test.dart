import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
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

void main() {
  late FakePocketBase fake;
  late PocketBaseClubRemoteDataSource source;

  void build(FakePbHandler handler, {bool signedIn = true}) {
    fake = FakePocketBase(onRequest: handler);
    final pb = fake.client;
    if (signedIn) pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': 'users'}));
    source = PocketBaseClubRemoteDataSource(() => pb, legacy: _MockLegacy.new);
  }

  group('inviteByCode', () {
    test('reads the invite by id with restricted fields', () async {
      build((_) => FakePocketBase.json(_rec('club_invite', {'id': 'ab23cd', 'kind': 'partner', 'club': 'c1'})));

      final invite = await source.inviteByCode('LIONS-AB23CD');

      expect(fake.lastCall.uri.path, '/api/collections/club_invite/records/ab23cd');
      expect(fake.lastCall.fields, contains('claimed_by'));
      expect(invite!.clubId, 'c1');
    });

    test('malformed code never reaches the server', () async {
      build((_) => FakePocketBase.json(const {}));

      expect(await source.inviteByCode('LIONS-!!'), isNull);
      expect(fake.calls, isEmpty);
    });

    test('404 is a missing invite', () async {
      build((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));

      expect(await source.inviteByCode('LIONS-AB23CD'), isNull);
    });

    test('claimed founder invite reads the founded club', () async {
      build((call) {
        if (call.uri.path.contains('club_invite')) {
          return FakePocketBase.json(
            _rec('club_invite', {'id': 'ab23cd', 'kind': 'founder', 'claimed_at': '2027-02-01 10:00:00.000Z'}),
          );
        }
        return FakePocketBase.json(
          FakePocketBase.listPage([
            _rec('club', {'id': 'c9', 'name': 'Lions Z'}),
          ]),
        );
      });

      final invite = await source.inviteByCode('LIONS-AB23CD');

      expect(fake.lastCall.filter, contains('founder_invite = "ab23cd"'));
      expect(invite!.clubId, 'c9');
      expect(invite.clubName, 'Lions Z');
    });
  });

  group('myClaimedInvites', () {
    test('is empty without a session', () async {
      build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])), signedIn: false);

      expect(await source.myClaimedInvites(), isEmpty);
      expect(fake.calls, isEmpty);
    });

    test('filters by claimed_by, newest first', () async {
      build(
        (_) => FakePocketBase.json(
          FakePocketBase.listPage([
            _rec('club_invite', {'id': 'ab23cd', 'kind': 'partner'}),
          ]),
        ),
      );

      final invites = await source.myClaimedInvites();

      expect(fake.lastCall.filter, contains('claimed_by = "u1"'));
      expect(fake.lastCall.sort, '-created');
      expect(invites, hasLength(1));
    });
  });

  group('hasAccess', () {
    test('true when the user has a club_access', () async {
      build((_) => FakePocketBase.json(FakePocketBase.listPage([_rec('club_access', {})])));

      expect(await source.hasAccess(), isTrue);
      expect(fake.lastCall.filter, contains('user = "u1"'));
      expect(fake.lastCall.query['perPage'], '1');
    });

    test('false when the list is empty', () async {
      build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));

      expect(await source.hasAccess(), isFalse);
    });
  });

  group('claimInvite', () {
    final claimed = ClubInvite(
      code: 'LIONS-AB23CD',
      kind: InviteKind.founder,
      role: ClubRole.president,
      claimedAt: DateTime.utc(2027, 3),
      claimedBy: 'u1',
      firstName: 'Carlos',
      lastName: 'Souza',
      whatsApp: '69999990002',
      createdAt: DateTime.utc(2027),
    );

    test('founder sends a batch with two requests', () async {
      build((_) => FakePocketBase.json(const <Object>[]));

      await source.claimInvite(InviteAcceptancePlan(claimed: claimed));

      expect(fake.lastCall.uri.path, '/api/batch');
      expect(fake.lastCall.batchRequests, hasLength(2));
    });

    test('partner sends a batch with six requests', () async {
      build((_) => FakePocketBase.json(const <Object>[]));
      const member = Member(id: 'm1', clubId: 'c1', firstName: 'Carlos', lastName: 'Souza');
      const access = ClubAccess(
        id: 'a1',
        clubId: 'c1',
        role: ClubRole.secretary,
        memberId: 'm1',
        memberName: 'Carlos Souza',
        authUserId: 'u1',
      );

      await source.claimInvite(
        InviteAcceptancePlan(
          claimed: claimed.copyWith(kind: InviteKind.partner, role: ClubRole.secretary, clubId: 'c1'),
          access: access,
          member: member,
          term: const Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.secretary, memberId: 'm1'),
          clubOfficerUpdate: const Club(
            id: 'c1',
            name: 'Lions A',
            city: '',
            state: '',
            division: '',
            district: '',
            cnpj: '',
            address: '',
            presidentName: '',
            presidentWhatsApp: '',
            secretaryName: 'Carlos Souza',
            secretaryWhatsApp: '69999990002',
            slug: '',
          ),
        ),
      );

      expect(fake.lastCall.batchRequests, hasLength(6));
    });

    test('server rejection surfaces as an exception', () async {
      build((_) => FakePocketBase.json(FakePocketBase.batchError(0, FakePocketBase.errorBody(404)), status: 400));

      await expectLater(
        source.claimInvite(InviteAcceptancePlan(claimed: claimed)),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('upsertTerm', () {
    const term = Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.president, memberId: 'm1');

    test('creates when there is none', () async {
      build((call) {
        if (call.method == 'GET') return FakePocketBase.json(FakePocketBase.listPage(const []));
        return FakePocketBase.json(_rec('term', {}));
      });

      await source.upsertTerm(term);

      expect(fake.calls.first.filter, contains('club = "c1"'));
      expect(fake.lastCall.method, 'POST');
      expect((fake.lastCall.body! as Map)['member'], 'm1');
    });

    test('updates only the member when it exists', () async {
      build((call) {
        if (call.method == 'GET') return FakePocketBase.json(FakePocketBase.listPage([_rec('term', {})]));
        return FakePocketBase.json(_rec('term', {}));
      });

      await source.upsertTerm(term);

      expect(fake.lastCall.method, 'PATCH');
      expect(fake.lastCall.body, {'member': 'm1'});
    });
  });
}
