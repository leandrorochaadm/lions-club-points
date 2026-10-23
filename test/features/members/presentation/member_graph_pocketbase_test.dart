import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/members/data/datasources/pocketbase_member_remote_data_source.dart';
import 'package:lions_club_points/features/members/domain/usecases/manage_members.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/fake_pocketbase.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  test('graph builds on PocketBase without reading the client', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
    addTearDown(container.dispose);

    expect(container.read(memberRemoteDataSourceProvider), isA<PocketBaseMemberRemoteDataSource>());
    expect(container.read(manageMembersProvider), isA<ManageMembers>());
  });

  test('clubMembers reads member records from PocketBase', () async {
    final fake = FakePocketBase(
      onRequest: (_) => FakePocketBase.json(
        FakePocketBase.listPage([
          {
            'id': 'm1',
            'collectionId': 'pbc_member',
            'collectionName': 'member',
            'created': '2027-01-01 10:00:00.000Z',
            'updated': '2027-01-01 10:00:00.000Z',
            'club': 'c1',
            'first_name': 'Ana',
            'last_name': 'Costa',
            'active': true,
          },
        ]),
      ),
    );
    final container = ProviderContainer(overrides: [pocketBaseProvider.overrideWithValue(fake.client)]);
    addTearDown(container.dispose);

    final members = await container.read(clubMembersProvider('c1').future);

    expect(fake.calls, hasLength(1));
    expect(fake.lastCall.uri.path, '/api/collections/member/records');
    expect(members.single.fullName, 'Ana Costa');
  });
}
