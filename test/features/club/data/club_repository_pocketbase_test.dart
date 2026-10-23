import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockSource extends Mock implements ClubRemoteDataSource {}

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

PocketBaseClubRemoteDataSource _pbSource(FakePbHandler handler) {
  final pb = FakePocketBase(onRequest: handler).client;
  pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': 'users'}));
  return PocketBaseClubRemoteDataSource(() => pb, legacy: _MockSource.new);
}

FakePbHandler _page(String collection, List<Map<String, dynamic>> items) =>
    (_) => FakePocketBase.json(FakePocketBase.listPage([for (final i in items) _rec(collection, i)]));

void main() {
  late _MockSource source;
  late ClubRepositoryImpl repo;

  setUp(() {
    source = _MockSource();
    repo = ClubRepositoryImpl(source);
  });

  group('over the remote data source', () {
    test('yearsWithActivity drops repeats, newest first', () async {
      when(() => source.yearsWithActivity('c1')).thenAnswer((_) async => [2025, 2026, 2025]);

      final result = await repo.yearsWithActivity('c1');

      expect(result.valueOrNull, [const LionsYear(2026), const LionsYear(2025)]);
    });

    test('yearsWithActivity empty', () async {
      when(() => source.yearsWithActivity('c1')).thenAnswer((_) async => []);

      expect((await repo.yearsWithActivity('c1')).valueOrNull, isEmpty);
    });

    test('publicYearsWithActivity empty is a success', () async {
      when(() => source.publicYearsWithActivity('s')).thenAnswer((_) async => []);

      final result = await repo.publicYearsWithActivity('s');

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isEmpty);
    });

    test('currentClub not found is NoClubForAccount', () async {
      when(() => source.currentClub()).thenThrow(const NotFoundException());

      expect((await repo.currentClub()).failureOrNull, isA<NoClubForAccount>());
    });

    test('yearStatus null is an open year', () async {
      when(() => source.yearStatus('c1', 2026)).thenAnswer((_) async => null);

      final result = await repo.yearStatus('c1', const LionsYear(2026));

      expect(result.valueOrNull, YearStatus.open(const LionsYear(2026)));
    });

    test('publicYearStatus null is an open year', () async {
      when(() => source.publicYearStatus('s', 2026)).thenAnswer((_) async => null);

      final result = await repo.publicYearStatus('s', const LionsYear(2026));

      expect(result.valueOrNull?.isClosed, isFalse);
    });

    test('closeYear maps permission and network errors', () async {
      when(() => source.closeYear('c1', 2026)).thenThrow(const PermissionDeniedException());
      expect((await repo.closeYear('c1', const LionsYear(2026))).failureOrNull, isA<PermissionDenied>());

      when(() => source.closeYear('c1', 2026)).thenThrow(const NetworkException());
      expect((await repo.closeYear('c1', const LionsYear(2026))).failureOrNull, isA<NetworkFailure>());
    });
  });

  group('over the PocketBase data source', () {
    FakePbHandler accessPage(String role) => _page('club_access', [
      {
        'id': 'a1',
        'club': 'c1',
        'role': role,
        'member': 'm1',
        'user': 'u1',
        'expand': {
          'member': {'id': 'm1', 'first_name': 'Maria', 'last_name': 'Silva'},
        },
      },
      {'id': 'a2', 'club': 'c1', 'role': 'secretary', 'member': '', 'user': ''},
    ]);

    test('access list carries the member name, empty when there is none', () async {
      final access = ClubAccessRepositoryImpl(_pbSource(accessPage('president')));

      final list = (await access.list('c1')).valueOrNull!;

      expect(list.first.role, ClubRole.president);
      expect(list.first.memberName, 'Maria Silva');
      expect(list.first.authUserId, 'u1');
      expect(list.last.memberName, '');
    });

    test('unknown role escapes the guard as an ArgumentError', () async {
      final access = ClubAccessRepositoryImpl(_pbSource(accessPage('xpto')));

      // `guard` só pega `AppException`; o `ArgumentError` do `fromApi` sobe.
      await expectLater(access.list('c1'), throwsArgumentError);
    });

    test('partnerInvite builds the code from the record id', () async {
      final access = ClubAccessRepositoryImpl(
        _pbSource(
          (call) => call.uri.path.contains('club_access')
              ? FakePocketBase.json(
                  FakePocketBase.listPage([
                    _rec('club_access', {'club': 'c1'}),
                  ]),
                )
              : FakePocketBase.json(
                  FakePocketBase.listPage([
                    _rec('club_invite', {
                      'id': 'ab23cd',
                      'role': 'secretary',
                      'expires_at': '2027-07-10 00:00:00.000Z',
                      'claimed_at': '',
                    }),
                  ]),
                ),
        ),
      );

      final invite = (await access.partnerInvite()).valueOrNull!;

      expect(invite.code, 'LIONS-AB23CD');
      expect(invite.role, ClubRole.secretary);
    });
  });
}
