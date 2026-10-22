import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/observability/telemetry.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/features/auth/data/pocketbase_auth_repository.dart';
import 'package:pocketbase/pocketbase.dart' show RecordModel;
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../helpers/fake_pocketbase.dart';
import '../../helpers/fake_session.dart';
import '../../helpers/fake_telemetry.dart';

void main() {
  late FakePocketBase fake;

  setUp(() => fake = FakePocketBase());

  ProviderContainer build() {
    final container = ProviderContainer(
      overrides: [pocketBaseProvider.overrideWithValue(fake.client)],
    );
    addTearDown(container.dispose);
    return container;
  }

  void signIn(Map<String, dynamic> record) => fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(record));

  test('the repository is built without the PocketBase client', () {
    final container = ProviderContainer(
      overrides: [
        supabaseClientProvider.overrideWithValue(
          SupabaseClient(
            'https://exemplo.supabase.co',
            'chave-de-teste',
            httpClient: MockClient((request) async => http.Response('[]', 200)),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(authRepositoryProvider), isA<PocketBaseAuthRepository>());
  });

  test('isSignedIn follows the auth store', () async {
    final container = build();
    final seen = <bool>[];
    container.listen(isSignedInProvider, (_, next) => seen.add(next), fireImmediately: true);
    container.listen(authChangesProvider, (_, _) {});

    signIn(userRecord());
    await pumpEventQueue();
    fake.client.authStore.clear();
    await pumpEventQueue();

    expect(seen, [false, true, false]);
  });

  test('authChanges emits on every save and clear', () async {
    final container = build();
    var emitted = 0;
    container.listen(authChangesProvider, (_, next) {
      if (next.hasValue) emitted++;
    });

    signIn(userRecord());
    await pumpEventQueue();
    fake.client.authStore.clear();
    await pumpEventQueue();

    expect(emitted, 2);
  });

  test('telemetry identity follows the session', () async {
    final telemetry = FakeTelemetry();
    final container = ProviderContainer(
      overrides: [
        pocketBaseProvider.overrideWithValue(fake.client),
        telemetryProvider.overrideWith((ref) => telemetry as Telemetry),
      ],
    );
    addTearDown(container.dispose);
    container.listen(telemetryIdentitySyncProvider, (_, _) {});

    signIn(userRecord(id: 'u9'));
    await pumpEventQueue();
    expect(telemetry.identities.last.userId, 'u9');

    fake.client.authStore.clear();
    await pumpEventQueue();
    expect(telemetry.identities.last.userId, isNull);
  });
}
