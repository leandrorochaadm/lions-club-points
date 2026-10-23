import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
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
  'id': 'ab23cd',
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

const _draft = ClubDraft(
  name: 'Lions Clube Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LC-9',
  cnpj: '12.345.678/0001-90',
  address: 'Rua A, 1',
);

void main() {
  late FakePocketBase fake;

  ProviderContainer build() {
    fake = FakePocketBase(
      onRequest: (call) {
        final path = call.uri.path;
        if (path == '/api/batch') return FakePocketBase.json(const []);
        if (path.contains('club_invite_contact')) {
          return FakePocketBase.json(
            _rec('club_invite_contact', {'first_name': 'Carlos', 'last_name': 'Souza', 'whatsapp': '(69) 99999-0002'}),
          );
        }
        if (path.contains('club_invite')) {
          return FakePocketBase.json(
            FakePocketBase.listPage([
              _rec('club_invite', {
                'kind': 'founder',
                'role': 'president',
                'claimed_at': '2027-02-01 10:00:00.000Z',
                'claimed_by': 'u1',
              }),
            ]),
          );
        }
        // club_access (hasAccess): no access yet.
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

  test('registerClub provider sends the whole club in one batch', () async {
    final container = build();

    final result = await container.read(registerClubProvider)(_draft);

    expect(result.isSuccess, isTrue);
    final batches = fake.calls.where((c) => c.uri.path == '/api/batch').toList();
    expect(batches, hasLength(1));
    expect(batches.single.batchRequests, hasLength(17));
    expect(result.valueOrNull!.partnerInvite.code, startsWith('LIONS-'));
  });
}
