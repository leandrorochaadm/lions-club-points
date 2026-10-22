import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/data/datasources/pocketbase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/fake_pocketbase.dart';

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

SupabaseClient _supabase() => SupabaseClient(
  'https://exemplo.supabase.co',
  'chave-de-teste',
  httpClient: MockClient((request) async => http.Response('[]', 200)),
);

void main() {
  late FakePocketBase fake;

  ProviderContainer build(Map<String, List<Map<String, dynamic>>> data) {
    fake = FakePocketBase(
      onRequest: (call) {
        final collection = call.uri.pathSegments.length > 2 ? call.uri.pathSegments[2] : '';
        return FakePocketBase.json(
          FakePocketBase.listPage([
            for (final item in data[collection] ?? const <Map<String, dynamic>>[]) _rec(collection, item),
          ]),
        );
      },
    );
    final pb = fake.client;
    pb.authStore.save(_token(), RecordModel({'id': 'u1', 'collectionName': 'users'}));
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        supabaseClientProvider.overrideWithValue(_supabase()),
        pocketBaseProvider.overrideWithValue(pb),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('wires the PocketBase data source with only the Supabase client overridden', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_supabase())]);
    addTearDown(container.dispose);

    expect(container.read(clubRemoteDataSourceProvider), isA<PocketBaseClubRemoteDataSource>());
  });

  test('current club comes from the access expand', () async {
    final container = build({
      'club_access': [
        {
          'club': 'c1',
          'user': 'u1',
          'expand': {
            'club': {'id': 'c1', 'name': 'Lions A', 'slug': 'lions-a', 'blocked_at': ''},
          },
        },
      ],
    });

    expect((await container.read(currentClubProvider.future)).name, 'Lions A');
  });

  test('year without a record is open', () async {
    final container = build({});

    final status = await container.read(yearStatusProvider('c1', const LionsYear(2026)).future);

    expect(status.isClosed, isFalse);
  });

  test('years come without repeats, newest first', () async {
    final container = build({
      'activity': [
        {'lions_year': 2025},
        {'lions_year': 2026},
        {'lions_year': 2025},
      ],
    });

    expect(await container.read(clubYearsProvider('c1').future), [const LionsYear(2026), const LionsYear(2025)]);
  });

  test('public reads always carry the slug', () async {
    final container = build({
      'public_club': [
        {
          'club': 'c1',
          'name': 'Lions A',
          'points_table': <Object>[],
          'years': [2026],
        },
      ],
    });

    await container.read(publicClubProvider('s').future);
    expect(fake.lastCall.query['slug'], 's');
    expect(await container.read(publicClubYearsProvider('s').future), [const LionsYear(2026)]);
    expect(fake.lastCall.query['slug'], 's');
    await container.read(publicYearStatusProvider('s', const LionsYear(2026)).future);
    expect(fake.lastCall.query['slug'], 's');
  });

  test('empty public_club is not found', () async {
    final container = build({});
    container.listen(publicClubProvider('s'), (_, _) {});

    await expectLater(container.read(publicClubProvider('s').future), throwsA(isA<NotFound>()));
  });

  test('accesses carry the member name', () async {
    final container = build({
      'club_access': [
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
      ],
    });

    final list = await container.read(clubAccessesProvider('c1').future);

    expect(list.single.memberName, 'Maria Silva');
    expect(list.single.role, ClubRole.president);
  });

  test('pending partner invite has a LIONS code', () async {
    final container = build({
      'club_access': [
        {'club': 'c1'},
      ],
      'club_invite': [
        {'id': 'ab23cd', 'role': 'secretary', 'expires_at': '2027-07-10 00:00:00.000Z', 'claimed_at': ''},
      ],
    });

    final invite = await container.read(partnerInviteProvider.future);

    expect(invite!.code, startsWith('LIONS-'));
  });
}
