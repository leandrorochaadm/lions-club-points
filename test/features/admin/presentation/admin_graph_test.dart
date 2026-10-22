import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';
import '../admin_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  test('o grafo monta sem ler o cliente do PocketBase', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
    addTearDown(container.dispose);
    expect(container.read(adminRepositoryProvider), isA<AdminRepositoryImpl>());
  });

  test('adminClubs lê o club do PocketBase', () async {
    final fake = FakePocketBase();
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));
    final container = ProviderContainer(
      overrides: [
        pocketBaseProvider.overrideWithValue(fake.client),
        supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(adminClubsProvider.future);

    expect(fake.calls.first.uri.path, '/api/collections/club/records');
  });

  test('adminInvites devolve o pendente primeiro', () async {
    final now = DateTime.utc(2026, 10, 21, 12);
    final repository = FakeAdminRepository(
      invites: [
        AdminInvite(code: 'LIONS-OLD', createdAt: DateTime.utc(2026, 10, 20), expiresAt: DateTime.utc(2026, 10, 1)),
        AdminInvite(code: 'LIONS-OPEN', createdAt: DateTime.utc(2026, 10, 1), expiresAt: DateTime.utc(2026, 12)),
      ],
    );
    final container = ProviderContainer(
      overrides: [adminRepositoryProvider.overrideWithValue(repository), nowProvider.overrideWithValue(now)],
    );
    addTearDown(container.dispose);

    final invites = await container.read(adminInvitesProvider.future);

    expect(invites.map((i) => i.code), ['LIONS-OPEN', 'LIONS-OLD']);
  });
}
