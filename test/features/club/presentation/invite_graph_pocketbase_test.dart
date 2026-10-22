import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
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

void main() {
  late FakePocketBase fake;

  ProviderContainer build(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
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

  test('the invite repository is the club repository itself', () {
    final container = build((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));

    expect(container.read(clubRepositoryProvider), isA<ClubRepositoryImpl>());
    expect(container.read(inviteRepositoryProvider), isA<InviteRepository>());
  });

  test('invite preview is computed from a PocketBase read', () async {
    final container = build(
      (_) => FakePocketBase.json(_rec('club_invite', {'kind': 'founder', 'role': '', 'club': ''})),
    );

    final preview = await container.read(invitePreviewProvider('LIONS-AB23CD').future);

    expect(fake.lastCall.uri.path, '/api/collections/club_invite/records/ab23cd');
    expect(preview.status, InviteStatus.valid);
  });

  test('missing invite is unknown', () async {
    final container = build((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));

    final preview = await container.read(invitePreviewProvider('LIONS-AB23CD').future);

    expect(preview.status, InviteStatus.unknown);
  });

  test('founder invite is pending with an unused claimed invite', () async {
    final container = build((call) {
      if (call.uri.path.contains('club_invite')) {
        return FakePocketBase.json(
          FakePocketBase.listPage([
            _rec('club_invite', {'kind': 'founder', 'claimed_at': '2027-02-01 10:00:00.000Z', 'claimed_by': 'u1'}),
          ]),
        );
      }
      return FakePocketBase.json(FakePocketBase.listPage(const []));
    });

    expect((await container.read(founderInviteProvider.future)).pending, isTrue);
  });
}
