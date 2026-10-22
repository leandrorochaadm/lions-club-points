import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';
import '../admin_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

void main() {
  final now = DateTime.utc(2026, 10, 21, 12);

  test('repositório de produção expõe o contrato novo', () {
    final container = ProviderContainer(overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())]);
    addTearDown(container.dispose);

    expect(container.read(adminRepositoryProvider), isA<AdminRepositoryImpl>());
    expect(container.read(adminManagementRepositoryProvider), isA<AdminManagementRepository>());
  });

  test('fake sem o contrato novo cai no caminho legado', () async {
    final repo = FakeAdminRepository();
    final container = ProviderContainer(
      overrides: [adminRepositoryProvider.overrideWithValue(repo), nowProvider.overrideWithValue(now)],
    );
    addTearDown(container.dispose);

    expect(container.read(adminManagementRepositoryProvider), isNull);
    await container.read(adminActionsProvider).revokeAccess(clubId: 'c1', role: ClubRole.president);

    expect(repo.revokedAccess, (clubId: 'c1', role: ClubRole.president));
  });

  test('emitir convite de fundação chega ao servidor com o prazo de 30 dias', () async {
    final fake = FakePocketBase(onRequest: (_) => FakePocketBase.json({'id': 'x'}));
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));
    final container = ProviderContainer(
      overrides: [
        pocketBaseProvider.overrideWithValue(fake.client),
        supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
        nowProvider.overrideWithValue(now),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(adminActionsProvider).issueFounderInvite(note: ' Lions X ');

    expect(result.isSuccess, isTrue);
    expect(fake.lastCall.method, 'POST');
    expect(fake.lastCall.uri.path, '/api/collections/club_invite/records');
    final body = fake.lastCall.body! as Map;
    expect(body, containsPair('kind', 'founder'));
    expect(body, containsPair('note', 'Lions X'));
    expect(DateTime.parse(body['expires_at'] as String).toUtc(), now.add(const Duration(days: 30)));
  });

  test('revogar acesso de cargo vago não escreve nada', () async {
    final fake = FakePocketBase();
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));
    final container = ProviderContainer(
      overrides: [
        pocketBaseProvider.overrideWithValue(fake.client),
        supabaseClientProvider.overrideWithValue(_MockSupabaseClient()),
        nowProvider.overrideWithValue(now),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(adminActionsProvider).revokeAccess(clubId: 'c1', role: ClubRole.president);

    expect(result.isSuccess, isFalse);
    expect(fake.calls.every((c) => c.method == 'GET'), isTrue);
  });
}
