import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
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

Map<String, dynamic> _rec(String collection, String id, Map<String, dynamic> data) => {
  'id': id,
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

const _club = Club(
  id: 'c1',
  name: 'Lions X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LC-9',
  cnpj: '12345678000190',
  address: 'Rua A, 1',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-x',
);

void main() {
  late FakePocketBase fake;

  ProviderContainer build() {
    fake = FakePocketBase(
      onRequest: (call) {
        final path = call.uri.path;
        if (path == '/api/batch') return FakePocketBase.json(const []);
        if (path.contains('/users/records/')) {
          return FakePocketBase.json(_rec('users', 'u2', {'email': '69999990002@clube.invalid'}));
        }
        if (path.contains('club_access')) {
          return FakePocketBase.json(
            FakePocketBase.listPage([
              _rec('club_access', 'ac1', {
                'club': 'c1',
                'role': 'president',
                'member': 'm1',
                'user': 'u1',
                'expand': {
                  'member': {'id': 'm1', 'first_name': 'Ana', 'last_name': 'Costa'},
                },
              }),
              _rec('club_access', 'ac2', {
                'club': 'c1',
                'role': 'secretary',
                'member': 'm2',
                'user': 'u2',
                'expand': {
                  'member': {'id': 'm2', 'first_name': 'Beto', 'last_name': 'Souza'},
                },
              }),
            ]),
          );
        }
        if (path.contains('club_invite')) {
          return FakePocketBase.json(
            FakePocketBase.listPage([
              _rec('club_invite', 'ab23cd', {'role': 'secretary', 'expires_at': '2027-07-10 00:00:00.000Z'}),
            ]),
          );
        }
        return FakePocketBase.json(FakePocketBase.listPage(const []));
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

  test('revoking sends one batch that only patches revoked_at', () async {
    final container = build();

    final result = await container.read(manageAccessProvider).revokePartnerInvite(_club);

    expect(result.isSuccess, isTrue);
    final batch = fake.calls.where((c) => c.uri.path == '/api/batch').single;
    expect(batch.batchRequests, hasLength(1));
    expect(batch.batchRequests.single['method'], 'PATCH');
    expect(batch.batchRequests.single['url'], '/api/collections/club_invite/records/ab23cd');
  });

  test('resetting the password reads the login and patches the user', () async {
    final container = build();

    final result = await container.read(manageAccessProvider).resetAccess(_club, ClubRole.secretary);

    expect(result.valueOrNull, '69999990002');
    final patch = fake.calls.where((c) => c.method == 'PATCH').single;
    expect(patch.uri.path, '/api/collections/users/records/u2');
    expect((patch.body as Map)['must_change_password'], isTrue);
  });

  test('the president cannot reset their own password', () async {
    final container = build();

    final result = await container.read(manageAccessProvider).resetAccess(_club, ClubRole.president);

    expect(result.isSuccess, isFalse);
    expect(fake.calls.where((c) => c.method == 'PATCH'), isEmpty);
  });
}
